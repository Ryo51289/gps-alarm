// FM01-FM05 (T47 §6): v1 saved places become favorite routes; trips are
// untouched; the migration is atomic; slots with one destination merge.
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/core/db/app_database.dart';
import 'package:napstop/core/trip/domain/favorite_route.dart';
import 'package:napstop/core/trip/domain/trip_destination.dart';

import '../../drift/app/generated/schema.dart';
import '../../drift/app/generated/schema_v1.dart' as v1;

v1.SavedPlacesCompanion _place(
  String slot,
  String name,
  double lat,
  double lng, {
  String? detail,
  String kind = 'train',
  int updatedAt = 1000,
}) => v1.SavedPlacesCompanion.insert(
  slot: slot,
  name: name,
  detail: Value(detail),
  kind: kind,
  lat: lat,
  lng: lng,
  updatedAt: updatedAt,
);

v1.TripsCompanion _trip(String id, int startedAt) => v1.TripsCompanion.insert(
  id: id,
  destinationName: 'Ga $id',
  destinationKind: 'train',
  destLat: 17.5,
  destLng: 106.6,
  destSource: 'saved_place',
  mode: 'time',
  timeThresholdMin: const Value(15),
  preAlertEnabled: 1,
  vehicleHint: 'train',
  startedAt: startedAt,
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  /// A v1 file with [places] and [trips], then the app database on it.
  Future<(InitializedSchema, AppDatabase)> openV1(
    List<v1.SavedPlacesCompanion> places, {
    List<v1.TripsCompanion> trips = const [],
    Future<void> Function(MigrationStep step)? hook,
  }) async {
    final schema = await verifier.schemaAt(1);
    final old = v1.DatabaseAtV1(schema.newConnection());
    await old.batch((b) {
      b
        ..insertAll(old.savedPlaces, places)
        ..insertAll(old.trips, trips);
    });
    await old.close();
    return (schema, AppDatabase(schema.newConnection(), hook));
  }

  test('FM01 three slots + five trips', () async {
    final (schema, db) = await openV1(
      [
        // Inserted out of order on purpose.
        _place('work', 'Bến xe Mỹ Đình', 21.0285, 105.7781, kind: 'coach'),
        _place(
          'home',
          'Ngõ 12 Láng Hạ',
          21.017,
          105.815,
          kind: 'address',
          updatedAt: 111,
        ),
        _place(
          'hometown',
          'Ga Vinh',
          18.6796,
          105.6813,
          detail: 'Nghệ An',
          updatedAt: 222,
        ),
      ],
      trips: [for (var i = 0; i < 5; i++) _trip('t$i', 100 + i)],
    );
    await verifier.migrateAndValidate(db, 2);
    final routes = await db.select(db.favoriteRoutes).get();
    routes.sort((a, b) => a.position.compareTo(b.position));
    expect(routes.map((r) => r.id), [
      'slot-home',
      'slot-hometown',
      'slot-work',
    ]);
    expect(routes.map((r) => r.position), [0, 1, 2]);
    expect(routes.map((r) => r.icon), [
      FavoriteIcon.home,
      FavoriteIcon.hometown,
      FavoriteIcon.work,
    ]);
    final hometown = routes[1];
    expect(hometown.destName, 'Ga Vinh');
    expect(hometown.destDetail, 'Nghệ An');
    expect(hometown.destKind, DestinationKind.train);
    expect(hometown.destLat, 18.6796);
    expect(hometown.destLng, 105.6813);
    expect(hometown.createdAt, 222);
    expect(hometown.updatedAt, 222);
    expect(routes[0].destKind, DestinationKind.address);
    expect(routes[2].destKind, DestinationKind.coach);
    for (final r in routes) {
      expect(r.label, isNull);
      expect(r.vehicleHint, isNull);
      expect(r.lastUsedAt, isNull);
      expect([
        r.mode,
        r.distanceThresholdM,
        r.timeThresholdMin,
        r.smartTargetMin,
        r.preAlertEnabled,
        r.alarmStyle,
        r.dismissMethod,
      ], everyElement(isNull));
    }
    final trips = await db.select(db.trips).get();
    expect(trips, hasLength(5));
    expect(trips.map((t) => t.destinationName).toSet(), {
      for (var i = 0; i < 5; i++) 'Ga t$i',
    });
    expect(trips.first.destSource, DestinationSource.savedPlace);
    final tables = schema.rawDatabase
        .select("SELECT name FROM sqlite_master WHERE type = 'table'")
        .map((r) => r['name']);
    expect(tables, isNot(contains('saved_places')));
    await db.close();
  });

  test('FM02 only work → position 0', () async {
    final (_, db) = await openV1([_place('work', 'Ga Huế', 16.45, 107.57)]);
    await verifier.migrateAndValidate(db, 2);
    final routes = await db.select(db.favoriteRoutes).get();
    expect(routes.single.id, 'slot-work');
    expect(routes.single.position, 0);
    expect(routes.single.icon, FavoriteIcon.work);
    await db.close();
  });

  test('FM03 empty v1 → empty table, schema matches v2', () async {
    final (_, db) = await openV1(const []);
    await verifier.migrateAndValidate(db, 2);
    expect(await db.select(db.favoriteRoutes).get(), isEmpty);
    await db.close();
  });

  test('FM04 failure at the drop step rolls everything back', () async {
    final (schema, db) = await openV1(
      [_place('home', 'Ga Vinh', 18.6796, 105.6813)],
      hook: (step) async {
        if (step == MigrationStep.dropSavedPlaces) {
          throw StateError('injected');
        }
      },
    );
    await expectLater(
      db.customSelect('SELECT 1').get(),
      throwsA(isA<StateError>()),
    );
    await db.close();
    final raw = schema.rawDatabase;
    expect(raw.select('PRAGMA user_version').single.values.single, 1);
    final tables = raw
        .select("SELECT name FROM sqlite_master WHERE type = 'table'")
        .map((r) => r['name'])
        .toSet();
    expect(tables, contains('saved_places'));
    expect(tables, isNot(contains('favorite_routes')));
    expect(raw.select('SELECT slot FROM saved_places').single['slot'], 'home');

    // A later open (no fault) migrates normally.
    final again = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(again, 2);
    expect(
      (await again.select(again.favoriteRoutes).get()).single.id,
      'slot-home',
    );
    await again.close();
  });

  group('FM05 slots with the same destination merge', () {
    Future<List<String>> ids(List<v1.SavedPlacesCompanion> places) async {
      final (_, db) = await openV1(places);
      await verifier.migrateAndValidate(db, 2);
      final routes = await db.select(db.favoriteRoutes).get();
      routes.sort((a, b) => a.position.compareTo(b.position));
      expect(routes.map((r) => r.position), [
        for (var i = 0; i < routes.length; i++) i,
      ]);
      await db.close();
      return [for (final r in routes) r.id];
    }

    test('home + work same → home kept', () async {
      expect(
        await ids([
          _place('work', 'Ga Hà Nội', 21.0245, 105.8412),
          _place('home', 'Ga Hà Nội', 21.0245, 105.8412),
          _place('hometown', 'Ga Vinh', 18.6796, 105.6813),
        ]),
        ['slot-home', 'slot-hometown'],
      );
    });

    test('work + hometown same → work kept (home → work → hometown)', () async {
      expect(
        await ids([
          _place('hometown', 'Ga Huế', 16.45, 107.57),
          _place('work', 'Ga Huế', 16.45004, 107.56996),
        ]),
        ['slot-work'],
      );
    });

    test('all three same → home only', () async {
      expect(
        await ids([
          for (final s in ['hometown', 'work', 'home'])
            _place(s, 'Ga Huế', 16.45, 107.57),
        ]),
        ['slot-home'],
      );
    });

    test('same name, coordinates ≥ 0.0001° apart → both kept', () async {
      expect(
        await ids([
          _place('home', 'Ga Huế', 16.45, 107.57),
          _place('work', 'Ga Huế', 16.4502, 107.57),
        ]),
        ['slot-home', 'slot-work'],
      );
    });

    test('same coordinates, other name → both kept', () async {
      expect(
        await ids([
          _place('home', 'Nhà', 16.45, 107.57),
          _place('hometown', 'Ga Huế', 16.45, 107.57),
        ]),
        ['slot-home', 'slot-hometown'],
      );
    });

    test('±∞ coordinates: migration completes, never merged (#10)', () async {
      expect(
        await ids([
          _place('home', 'Ga X', double.infinity, 105),
          _place('work', 'Ga X', double.infinity, 105),
          _place('hometown', 'Ga Y', 18, double.negativeInfinity),
        ]),
        ['slot-home', 'slot-hometown', 'slot-work'],
      );
    });
  });
}
