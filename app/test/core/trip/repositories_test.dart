// R02-R05 (R02 = T47 FR01-FR06): repositories over an in-memory database,
// and the database directory.
import 'dart:io';

import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/core/bridge/core_api.g.dart';
import 'package:napstop/core/db/app_database.dart';
import 'package:napstop/core/db/connection.dart';
import 'package:napstop/core/preferences/trip_settings.dart';
import 'package:napstop/core/trip/data/favorite_routes_repository.dart';
import 'package:napstop/core/trip/data/trips_repository.dart';
import 'package:napstop/core/trip/domain/favorite_route.dart';
import 'package:napstop/core/trip/domain/trip_destination.dart';
import 'package:napstop/core/trip/domain/trip_draft.dart';
import 'package:napstop/core/trip/domain/trip_record.dart';
import 'package:path/path.dart' as p;

import '../../helpers/app_harness.dart';
import '../../helpers/trip_fixtures.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = memoryDatabase());
  tearDown(() => db.close());

  group('R02 / T47 FavoriteRoutesRepository', () {
    var ids = 0;
    var now = DateTime.utc(2026, 12, 16, 8);
    DriftFavoriteRoutesRepository repo() => DriftFavoriteRoutesRepository(
      db,
      newId: () => 'id${++ids}',
      clock: () => now,
    );
    const ownSettings = TripSettings(
      mode: AlarmModeMsg.time,
      distanceThresholdM: 1000,
      timeThresholdMin: 30,
      preAlertEnabled: false,
      alarmStyle: AlarmStyle.vibrateOnly,
      dismissMethod: DismissMethodMsg.math,
      smartTargetMin: 10,
    );
    FavoriteRouteInput input(
      TripDestination d, {
      FavoriteIcon icon = FavoriteIcon.star,
      TripSettings? settings,
      String? label,
    }) => FavoriteRouteInput(
      icon: icon,
      destination: d,
      settings: settings,
      label: label,
    );

    setUp(() {
      ids = 0;
      now = DateTime.utc(2026, 12, 16, 8);
    });

    test('FR01 save 3, remove the middle, restore it in place', () async {
      final r = repo();
      final emissions = <List<String>>[];
      final sub = r.watchAll().listen(
        (routes) => emissions.add([for (final x in routes) x.id]),
      );
      await r.save(input(kGaDongHoi, icon: FavoriteIcon.home));
      await r.save(input(kGaHue, settings: ownSettings, label: ' Về quê '));
      await r.save(input(kBenXeMyDinh, icon: FavoriteIcon.work));
      final middle = (await r.byId('id2'))!;
      expect(middle.position, 1);
      expect(middle.label, 'Về quê');
      expect(middle.settings, ownSettings);
      expect(middle.createdAtMs, now.millisecondsSinceEpoch);
      await r.remove('id2');
      var all = await r.watchAll().first;
      expect(all.map((x) => (x.id, x.position)), [('id1', 0), ('id3', 1)]);
      await r.restore(middle);
      all = await r.watchAll().first;
      expect(all.map((x) => (x.id, x.position)), [
        ('id1', 0),
        ('id2', 1),
        ('id3', 2),
      ]);
      expect(all[1], middle);
      await pumpEventQueue();
      expect(emissions.last, ['id1', 'id2', 'id3']);
      await sub.cancel();
    });

    test(
      'FR02 same destination without id updates the existing route',
      () async {
        final r = repo();
        final a = await r.save(input(kGaDongHoi, icon: FavoriteIcon.home));
        expect(a.kind, FavoriteSaveKind.inserted);
        // Same name, coordinates within 0.00004°.
        const near = TripDestination(
          name: 'Ga Đồng Hới',
          lat: 17.47834,
          lng: 106.60026,
          kind: DestinationKind.train,
        );
        final b = await r.save(input(near, settings: ownSettings));
        expect(b, (id: a.id, kind: FavoriteSaveKind.updated));
        final all = await r.watchAll().first;
        expect(all.single.id, a.id);
        expect(all.single.settings, ownSettings);
        expect((await r.byDestination(kGaDongHoi))?.id, a.id);
        expect(await r.byDestination(kGaHue), isNull);
      },
    );

    test('FR02b edit onto the destination of another route merges', () async {
      final r = repo();
      await r.save(input(kGaDongHoi));
      final hue = await r.save(input(kGaHue, icon: FavoriteIcon.work));
      final res = await r.save(
        input(kGaDongHoi, icon: FavoriteIcon.work),
        id: hue.id,
      );
      expect(res, (id: hue.id, kind: FavoriteSaveKind.mergedIntoExisting));
      final all = await r.watchAll().first;
      expect(all.map((x) => (x.id, x.position)), [(hue.id, 0)]);
      expect(all.single.destination, kGaDongHoi);
    });

    test('FR03 home icon taken: the other route becomes star', () async {
      final r = repo();
      final a = await r.save(input(kGaDongHoi, icon: FavoriteIcon.home));
      final b = await r.save(input(kGaHue, icon: FavoriteIcon.home));
      expect((await r.byId(a.id))!.icon, FavoriteIcon.star);
      expect((await r.byId(b.id))!.icon, FavoriteIcon.home);
    });

    test('FR04 10 routes: the 11th throws, nothing changes', () async {
      final r = repo();
      for (var i = 0; i < kMaxFavoriteRoutes; i++) {
        await r.save(
          input(
            TripDestination(
              name: 'Ga $i',
              lat: 10.0 + i,
              lng: 106,
              kind: DestinationKind.train,
            ),
          ),
        );
      }
      final before = await r.watchAll().first;
      await expectLater(
        r.save(input(kGaHue)),
        throwsA(isA<FavoriteLimitException>()),
      );
      expect(await r.watchAll().first, before);
      // Updating one of them still works.
      final upd = await r.save(input(before.first.destination, label: 'X'));
      expect(upd.kind, FavoriteSaveKind.updated);
    });

    test('FR05 invalid input → ArgumentError without values', () async {
      final r = repo();
      const bad = TripDestination(
        name: 'Secret Place',
        lat: 91,
        lng: 0,
        kind: DestinationKind.pin,
      );
      for (final call in [
        () => r.save(input(bad)),
        () => r.save(input(kGaHue, label: '   ')),
        () => r.save(input(kGaHue, label: 'x' * 41)),
        () => r.save(
          input(kGaHue, settings: ownSettings.copyWith(timeThresholdMin: 99)),
        ),
        () => r.save(input(kGaHue), id: 'missing'),
      ]) {
        await expectLater(
          call,
          throwsA(
            isA<ArgumentError>().having(
              (e) => e.toString(),
              'toString',
              allOf(isNot(contains('Secret')), isNot(contains('91'))),
            ),
          ),
        );
      }
      expect(await r.watchAll().first, isEmpty);
    });

    test('FR05 partial or unknown settings columns read as defaults', () async {
      final r = repo();
      final a = await r.save(input(kGaDongHoi, settings: ownSettings));
      final b = await r.save(input(kGaHue, settings: ownSettings));
      await db.customUpdate(
        "UPDATE favorite_routes SET alarm_style = 'laser' WHERE id = ?",
        variables: [Variable.withString(a.id)],
      );
      await db.customUpdate(
        'UPDATE favorite_routes SET dismiss_method = NULL WHERE id = ?',
        variables: [Variable.withString(b.id)],
      );
      expect((await r.byId(a.id))!.settings, isNull);
      expect((await r.byId(b.id))!.settings, isNull);
    });

    test('FR06 reorder: permutation only', () async {
      final r = repo();
      await r.save(input(kGaDongHoi));
      await r.save(input(kGaHue));
      await r.save(input(kBenXeMyDinh));
      for (final bad in [
        ['id1', 'id2'],
        ['id1', 'id2', 'id3', 'id4'],
        ['id1', 'id1', 'id2'],
      ]) {
        await expectLater(r.reorder(bad), throwsArgumentError);
      }
      await r.reorder(['id3', 'id1', 'id2']);
      final all = await r.watchAll().first;
      expect(all.map((x) => (x.id, x.position)), [
        ('id3', 0),
        ('id1', 1),
        ('id2', 2),
      ]);
    });

    test('markUsed sets last used; unknown id is a no-op', () async {
      final r = repo();
      await r.save(input(kGaHue));
      await r.markUsed('id1', 42);
      await r.markUsed('nope', 43);
      expect((await r.byId('id1'))!.lastUsedAtMs, 42);
    });

    test('vehicle hint: null follows the kind, a stored one wins', () async {
      final r = repo();
      await r.save(
        const FavoriteRouteInput(
          icon: FavoriteIcon.star,
          destination: kBenXeMyDinh,
          vehicleHint: VehicleKindMsg.bus,
        ),
      );
      await r.save(input(kGaHue));
      expect((await r.byId('id1'))!.vehicleHint, VehicleKindMsg.bus);
      expect((await r.byId('id2'))!.vehicleHint, VehicleKindMsg.train);
    });
  });

  group('R03 TripsRepository', () {
    test('every field round-trips; delete; duplicate id fails', () async {
      final repo = DriftTripsRepository(db);
      const alarm = TripAlarmChoice(
        mode: AlarmModeMsg.distance,
        distanceThresholdM: 1500,
        preAlertEnabled: false,
      );
      final started = TripRecord.started(
        id: 'trip-42',
        draft: const TripDraft(
          destination: kGaDongHoi,
          source: DestinationSource.mapPin,
          vehicleHint: VehicleKindMsg.coach,
        ),
        alarm: alarm,
        startedAtMs: 1700000000000,
        simulated: true,
      );
      await repo.insertStarted(started);
      expect(await repo.byId('trip-42'), started);

      // T28 will write these from FinishedTripMsg.
      await db.customUpdate(
        'UPDATE trips SET ended_at = ?, result = ?, end_reason = ?, '
        'alarm_at = ?, alarm_reason = ?, dismissed_at = ?, snooze_count = ?, '
        'travelled_m = ?, vehicle_guess = ? WHERE id = ?',
        variables: [
          for (final v in [
            1700000900000,
            'cancelled',
            'user_stop',
            1700000800000,
            'smart_slow_distance',
            1700000850000,
            2,
            123456,
            'bus',
            'trip-42',
          ])
            Variable(v),
        ],
      );
      const full = TripRecord(
        id: 'trip-42',
        destination: kGaDongHoi,
        source: DestinationSource.mapPin,
        alarm: alarm,
        vehicleHint: VehicleKindMsg.coach,
        simulated: true,
        startedAtMs: 1700000000000,
        endedAtMs: 1700000900000,
        result: TripOutcomeMsg.cancelled,
        endReason: EndReasonMsg.userStop,
        alarmAtMs: 1700000800000,
        alarmReason: AlarmReasonMsg.smartSlowDistance,
        dismissedAtMs: 1700000850000,
        snoozeCount: 2,
        travelledM: 123456,
        vehicleGuess: VehicleKindMsg.bus,
      );
      expect(await repo.byId('trip-42'), full);

      await expectLater(repo.insertStarted(started), throwsA(anything));

      await repo.delete('trip-42');
      expect(await repo.byId('trip-42'), isNull);
      expect(await repo.byId('nope'), isNull);
    });

    test('insertStarted validates destination and alarm', () async {
      final repo = DriftTripsRepository(db);
      await expectLater(
        repo.insertStarted(
          sampleRecord(
            id: 'a',
            destination: const TripDestination(
              name: ' ',
              lat: 0,
              lng: 0,
              kind: DestinationKind.pin,
            ),
          ),
        ),
        throwsArgumentError,
      );
      await expectLater(
        repo.insertStarted(
          sampleRecord(
            id: 'b',
            alarm: const TripAlarmChoice(
              mode: AlarmModeMsg.time,
              preAlertEnabled: true,
            ),
          ),
        ),
        throwsArgumentError,
      );
      expect(await repo.byId('a'), isNull);
      expect(await repo.byId('b'), isNull);
    });
  });

  test('R04 recent destinations: no simulated, dedup, newest first', () async {
    final repo = DriftTripsRepository(db);
    final emissions = <List<String>>[];
    for (final r in [
      sampleRecord(id: 'old-dh', startedAtMs: 10),
      sampleRecord(id: 'hue', destination: kGaHue, startedAtMs: 20),
      sampleRecord(
        id: 'sim',
        destination: kBenXeMyDinh,
        startedAtMs: 30,
        simulated: true,
      ),
      sampleRecord(id: 'new-dh', startedAtMs: 40),
      sampleRecord(id: 'home', destination: kHomeAddress, startedAtMs: 5),
    ]) {
      await repo.insertStarted(r);
    }
    final sub = repo
        .watchRecentDestinations()
        .map((list) => list.map((r) => r.id).toList())
        .listen(emissions.add);
    addTearDown(sub.cancel);
    await pumpEventQueue();
    expect(emissions.last, ['new-dh', 'hue', 'home']);

    await repo.insertStarted(
      sampleRecord(id: 'vinh', destination: kHometown, startedAtMs: 50),
    );
    await pumpEventQueue();
    expect(emissions, hasLength(2));
    expect(emissions.last, ['vinh', 'new-dh', 'hue']);
  });

  test('R05 appDatabaseDirectory is <support>/napstop_db, created', () async {
    final tmp = await Directory.systemTemp.createTemp('napstop_r05');
    addTearDown(() => tmp.delete(recursive: true));
    final dir = await appDatabaseDirectory(supportDirectory: () async => tmp);
    expect(dir.path, p.join(tmp.path, 'napstop_db'));
    expect(dir.existsSync(), isTrue);
    expect(kDatabaseDirName, 'napstop_db');
    expect(kDatabaseName, 'napstop');
    // Idempotent.
    final again = await appDatabaseDirectory(supportDirectory: () async => tmp);
    expect(again.path, dir.path);
  });
}
