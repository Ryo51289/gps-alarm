// T42.1 U18: watchCompletedRealTripCount on drift (in-memory), D7.

import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/core/bridge/core_api.g.dart';
import 'package:napstop/core/db/app_database.dart';
import 'package:napstop/core/trip/data/trips_repository.dart';

import '../../../helpers/app_harness.dart';
import '../../../helpers/trip_fixtures.dart';

void main() {
  late AppDatabase db;
  late DriftTripsRepository repo;

  setUp(() {
    db = memoryDatabase();
    repo = DriftTripsRepository(db);
  });
  tearDown(() => db.close());

  Future<void> finished(
    String id,
    TripOutcomeMsg? outcome, {
    bool simulated = false,
  }) async {
    await repo.insertStarted(sampleRecord(id: id, simulated: simulated));
    if (outcome != null) {
      await repo.applyFinished(finishedTrip(id, outcome: outcome));
    }
  }

  test('U18 counts real onTime/missed/snoozed only; stream follows', () async {
    expect(await repo.watchCompletedRealTripCount().first, 0);
    await finished('onTime', TripOutcomeMsg.onTime);
    await finished('missed', TripOutcomeMsg.missed);
    await finished('snoozed', TripOutcomeMsg.snoozed);
    await finished('cancelled', TripOutcomeMsg.cancelled);
    await finished('running', null);
    await finished('sim', TripOutcomeMsg.onTime, simulated: true);

    final values = <int>[];
    final sub = repo.watchCompletedRealTripCount().listen(values.add);
    addTearDown(sub.cancel);
    await pumpEventQueue();
    expect(values.last, 3);

    await finished('onTime2', TripOutcomeMsg.onTime);
    await pumpEventQueue();
    expect(values.last, 4);

    // The running trip finishing as cancelled changes nothing.
    await repo.applyFinished(
      finishedTrip('running', outcome: TripOutcomeMsg.cancelled),
    );
    await pumpEventQueue();
    expect(values.last, 4);
  });
}
