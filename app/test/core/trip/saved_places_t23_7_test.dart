// T23.7 (as favorite routes since T47): changing the destination of a route
// with each icon persists for every destination kind and survives closing
// and reopening the database file (app restart).
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/core/db/app_database.dart';
import 'package:napstop/core/trip/data/favorite_routes_repository.dart';
import 'package:napstop/core/trip/domain/favorite_route.dart';
import 'package:napstop/core/trip/domain/trip_destination.dart';
import 'package:path/path.dart' as p;

import '../../helpers/trip_fixtures.dart';

/// One destination per kind; the address and bus stop mimic T23.5 / T24.3
/// (long Vietnamese detail, no detail).
const Map<DestinationKind, TripDestination> _byKind = {
  DestinationKind.train: kGaDongHoi,
  DestinationKind.coach: kBenXeMyDinh,
  DestinationKind.bus: TripDestination(
    name: 'Trạm buýt Kim Mã',
    lat: 21.0313,
    lng: 105.8237,
    kind: DestinationKind.bus,
    detail: 'Hà Nội',
  ),
  DestinationKind.address: TripDestination(
    name: '54 Nguyễn Trãi',
    lat: 21.0003,
    lng: 105.8167,
    kind: DestinationKind.address,
    detail: 'Thượng Đình, Thanh Xuân, Hà Nội, Việt Nam',
  ),
  DestinationKind.pin: TripDestination(
    name: 'Điểm đã ghim',
    lat: 10.7769,
    lng: 106.7009,
    kind: DestinationKind.pin,
  ),
};

void main() {
  late Directory dir;
  late File file;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('t23_7_');
    file = File(p.join(dir.path, 'napstop.sqlite'));
  });
  tearDown(() => dir.delete(recursive: true));

  AppDatabase open() => AppDatabase(NativeDatabase(file));
  var ids = 0;
  DriftFavoriteRoutesRepository repoOf(
    AppDatabase db, {
    DateTime Function()? clock,
  }) => DriftFavoriteRoutesRepository(
    db,
    newId: () => 'id${++ids}',
    clock: clock,
  );
  const slots = [FavoriteIcon.home, FavoriteIcon.hometown, FavoriteIcon.work];

  for (final slot in slots) {
    for (final kind in DestinationKind.values) {
      test(
        '${slot.name}: change to ${kind.name} persists after reopen',
        () async {
          var now = DateTime.utc(2026, 11, 12, 8);
          var db = open();
          var repo = repoOf(db, clock: () => now);
          // A route that already exists (update, not insert).
          final created = await repo.save(
            FavoriteRouteInput(icon: slot, destination: kHometown),
          );
          final emissions = <List<FavoriteRoute>>[];
          final sub = repo.watchAll().listen(emissions.add);
          await pumpEventQueue();

          now = DateTime.utc(2026, 11, 12, 9);
          final next = _byKind[kind]!;
          final res = await repo.save(
            FavoriteRouteInput(icon: slot, destination: next),
            id: created.id,
          );
          expect(res.kind, FavoriteSaveKind.updated);
          await pumpEventQueue();
          expect(emissions.last.single.destination, next);
          await sub.cancel();
          await db.close();

          db = open();
          addTearDown(db.close);
          repo = repoOf(db);
          final saved = await repo.byId(created.id);
          expect(saved?.destination, next);
          expect(saved?.icon, slot);
          expect(saved?.updatedAtMs, now.millisecondsSinceEpoch);
          expect((await repo.watchAll().first).single.destination, next);
        },
      );
    }
  }

  test(
    'all three routes changed in turn, every kind, survive reopen',
    () async {
      var db = open();
      var repo = repoOf(db);
      final idOf = <FavoriteIcon, String>{};
      for (final (i, slot) in slots.indexed) {
        idOf[slot] = (await repo.save(
          FavoriteRouteInput(
            icon: slot,
            destination: TripDestination(
              name: 'Start $i',
              lat: 10.0 + i,
              lng: 106,
              kind: DestinationKind.train,
            ),
          ),
        )).id;
      }
      const kinds = DestinationKind.values;
      for (var i = 0; i < kinds.length; i++) {
        final slot = slots[i % slots.length];
        await repo.save(
          FavoriteRouteInput(icon: slot, destination: _byKind[kinds[i]]!),
          id: idOf[slot],
        );
      }
      final before = await repo.watchAll().first;
      await db.close();

      db = open();
      addTearDown(db.close);
      repo = repoOf(db);
      expect(await repo.watchAll().first, before);
      expect(before.length, 3);
    },
  );
}
