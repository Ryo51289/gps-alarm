// T47 tester: upgrade of a REAL v1 database file (written by the v1 app code,
// not by the generated schema_v1 helper).
//
// fixtures/napstop_v1_t47.sqlite was written at commit 185e423 (schema v1)
// with DriftSavedPlacesRepository + DriftTripsRepository on a
// NativeDatabase(File):
//   upsert(work,     Ga Hà Nội 21.02452, 105.84113, train, 'Hà Nội')
//   upsert(hometown, kHometown)                           (Ga Vinh)
//   upsert(home,     Ga Hà Nội 21.024524, 105.841128, train, 'Hà Nội')
//     → home and work are the same destination key (review T47 #5)
//   insertStarted a (Ga Hà Nội, 1), b (kGaHue, 2), c (kGaDongHoi, 3,
//   simulated); applyFinished(a, cancelled). updated_at: 1765000001000
//   (work), …2000 (hometown), …3000 (home). PRAGMA user_version = 1.
// The fixture is copied before every open; never written in place.
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/app/router/app_routes.dart';
import 'package:napstop/core/bridge/core_bridge.dart';
import 'package:napstop/core/db/app_database.dart';
import 'package:napstop/core/trip/domain/favorite_route.dart';
import 'package:napstop/core/trip/domain/trip_destination.dart';
import 'package:napstop/features/favorites/presentation/widgets/favorite_route_tile.dart';

import '../../helpers/app_harness.dart';

const String _fixture = 'test/core/db/fixtures/napstop_v1_t47.sqlite';

File _copy() {
  final dir = Directory.systemTemp.createTempSync('napstop_v1_');
  addTearDown(() {
    try {
      dir.deleteSync(recursive: true);
    } on FileSystemException {
      // Windows may still hold the file; temp dir only.
    }
  });
  return File(_fixture).copySync('${dir.path}/napstop.sqlite');
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('the fixture is a v1 file with three slots', () {
    final bytes = File(_fixture).readAsBytesSync();
    expect(String.fromCharCodes(bytes.take(15)), 'SQLite format 3');
  });

  test('real v1 file → v2: Nhà + Công ty on one point merge into Nhà; Quê '
      'kept; trips untouched; schema = v2', () async {
    final file = _copy();
    final db = AppDatabase(NativeDatabase(file));
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.single, 2);
    await db.validateDatabaseSchema();

    final routes = await db.select(db.favoriteRoutes).get();
    routes.sort((a, b) => a.position.compareTo(b.position));
    expect(routes.map((r) => r.id), ['slot-home', 'slot-hometown']);
    expect(routes.map((r) => r.position), [0, 1]);
    expect(routes.map((r) => r.icon), [
      FavoriteIcon.home,
      FavoriteIcon.hometown,
    ]);
    final home = routes.first;
    expect(home.destName, 'Ga Hà Nội');
    expect(home.destDetail, 'Hà Nội');
    expect(home.destKind, DestinationKind.train);
    // Home's own coordinates (the kept slot), not work's.
    expect(home.destLat, 21.024524);
    expect(home.destLng, 105.841128);
    expect(home.createdAt, 1765000003000);
    expect(home.updatedAt, 1765000003000);
    expect(routes[1].destName, 'Ga Vinh');
    expect(routes[1].destDetail, 'Nghệ An');
    for (final r in routes) {
      expect(r.label, isNull);
      expect(r.mode, isNull);
      expect(r.vehicleHint, isNull);
    }

    final trips = await db.select(db.trips).get();
    expect(trips.map((t) => t.id).toSet(), {'a', 'b', 'c'});
    final a = trips.firstWhere((t) => t.id == 'a');
    expect(a.result, TripOutcomeMsg.cancelled);
    expect(a.destinationName, 'Ga Hà Nội');
    expect(trips.firstWhere((t) => t.id == 'c').simulated, isTrue);

    final tables = await db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
        .map((r) => r.read<String>('name'))
        .get();
    expect(tables, isNot(contains('saved_places')));
    await db.close();

    // A second open is a no-op (already v2).
    final again = AppDatabase(NativeDatabase(file));
    expect((await again.select(again.favoriteRoutes).get()).length, 2);
    await again.close();
  });

  testWidgets('after the upgrade: screen 1 shows Nhà + Quê, one tap starts '
      'Nhà with its own point', (tester) async {
    final db = AppDatabase(NativeDatabase(_copy()));
    final h = await pumpAppHarness(tester, db: db);
    final tiles = find.byType(FavoriteRouteTile);
    expect(tiles, findsNWidgets(2));
    expect(tester.widgetList<FavoriteRouteTile>(tiles).map((t) => t.route.id), [
      'slot-home',
      'slot-hometown',
    ]);
    expect(find.text('Công ty'), findsNothing);
    expect(
      find.descendant(
        of: tiles.first,
        matching: find.text('Ga Hà Nội · Theo mặc định'),
      ),
      findsOneWidget,
    );
    await tester.tap(tiles.first);
    await tester.pumpAndSettle();
    expect(h.bridge.callCount('startTrip'), 1);
    final call = h.bridge.startTripCalls.single;
    expect(call.config.destinationName, 'Ga Hà Nội');
    expect(call.destLat, 21.024524);
    expect(call.destLng, 105.841128);
    expect(h.location, AppRoutes.tracking);
    h.router.go(AppRoutes.home);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Switch>(
            find.descendant(of: tiles.first, matching: find.byType(Switch)),
          )
          .value,
      isTrue,
    );
  });
}
