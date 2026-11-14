// T42.1 round 2 (test report #1): after a return on screen the trip is
// unknown until a fresh native snapshot answers.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/core/bridge/core_bridge.dart';
import 'package:napstop/core/bridge/core_bridge_provider.dart';
import 'package:napstop/core/trip/trip_providers.dart';
import 'package:napstop/features/monetization/domain/ad_decision.dart';
import 'package:napstop/features/monetization/domain/ads_config.dart';
import 'package:napstop/features/monetization/presentation/monetization_providers.dart';

import '../../../helpers/fake_core_bridge.dart';

const AdSlotVisit _back = (slot: AdSlotId.home, visit: 1);

const ActiveTripSummary _summary = ActiveTripSummary(
  tripId: 't',
  destinationName: 'Ga Huế',
  phase: TripPhaseMsg.tracking,
);

void main() {
  group('trustedTripPresence', () {
    const none = TripPresence.none;
    const active = TripPresence.active;
    const unknown = TripPresence.unknown;
    final cases = <(TripPresence, TripPresence?, TripPresence)>[
      (none, null, none),
      (active, null, active),
      (unknown, null, unknown),
      (none, none, none),
      (none, unknown, unknown),
      (none, active, active),
      (active, none, active),
      (active, unknown, active),
      (unknown, none, unknown),
      (unknown, active, active),
      (unknown, unknown, unknown),
    ];
    for (final (followed, recheck, expected) in cases) {
      test('${followed.name} + ${recheck?.name ?? 'no recheck'} → '
          '${expected.name}', () {
        expect(trustedTripPresence(followed, recheck: recheck), expected);
      });
    }
  });

  test('followedTripPresence: loading → unknown; null → none; trip → '
      'active; stale value while reloading stays as is', () {
    expect(
      followedTripPresence(const AsyncLoading<ActiveTripSummary?>()),
      TripPresence.unknown,
    );
    expect(
      followedTripPresence(const AsyncData<ActiveTripSummary?>(null)),
      TripPresence.none,
    );
    expect(
      followedTripPresence(const AsyncData<ActiveTripSummary?>(_summary)),
      TripPresence.active,
    );
    expect(
      followedTripPresence(
        AsyncError<ActiveTripSummary?>(StateError('x'), StackTrace.empty),
      ),
      TripPresence.unknown,
    );
  });

  test('recheckedTripPresence: loading or error → unknown', () {
    expect(
      recheckedTripPresence(const AsyncLoading<TripPresence>()),
      TripPresence.unknown,
    );
    expect(
      recheckedTripPresence(
        AsyncError<TripPresence>(StateError('x'), StackTrace.empty),
      ),
      TripPresence.unknown,
    );
    expect(
      recheckedTripPresence(const AsyncData(TripPresence.none)),
      TripPresence.none,
    );
    expect(
      recheckedTripPresence(const AsyncData(TripPresence.active)),
      TripPresence.active,
    );
  });

  group('adTripRecheckProvider', () {
    /// A container whose followed trip is [feed] (already loaded, so its
    /// first value is not a change) and whose bridge is [bridge].
    Future<ProviderContainer> containerFor(
      FakeCoreBridge bridge, {
      StreamController<ActiveTripSummary?>? feed,
    }) async {
      final trips = feed ?? StreamController<ActiveTripSummary?>.broadcast();
      addTearDown(trips.close);
      final container = ProviderContainer(
        overrides: [
          coreBridgeProvider.overrideWithValue(bridge),
          activeTripProvider.overrideWith((ref) async* {
            yield null;
            yield* trips.stream;
          }),
        ],
      );
      addTearDown(container.dispose);
      final followed = container.listen(activeTripProvider, (_, _) {});
      addTearDown(followed.close);
      await container.read(activeTripProvider.future);
      return container;
    }

    Future<TripPresence> read(FakeCoreBridge bridge) async {
      final container = await containerFor(bridge);
      final sub = container.listen(adTripRecheckProvider(_back), (_, _) {});
      addTearDown(sub.close);
      return await container.read(adTripRecheckProvider(_back).future);
    }

    test('no trip → none', () async {
      expect(await read(FakeCoreBridge()), TripPresence.none);
    });

    test('running trip → active', () async {
      expect(
        await read(FakeCoreBridge()..active = activeTrip()),
        TripPresence.active,
      );
    });

    test('ended trip → none', () async {
      expect(
        await read(
          FakeCoreBridge()..active = activeTrip(phase: TripPhaseMsg.ended),
        ),
        TripPresence.none,
      );
    });

    test('bridge or other error → unknown (no ad)', () async {
      expect(
        await read(FakeCoreBridge()..currentTripError = StateError('boom')),
        TripPresence.unknown,
      );
    });

    test('reads the bridge once per visit, not before it is asked', () async {
      final bridge = FakeCoreBridge();
      final container = await containerFor(bridge);
      expect(bridge.callCount('currentTrip'), 0);
      final gate = Completer<void>();
      bridge.currentTripGate = gate;
      final sub = container.listen(adTripRecheckProvider(_back), (_, _) {});
      addTearDown(sub.close);
      expect(
        recheckedTripPresence(container.read(adTripRecheckProvider(_back))),
        TripPresence.unknown,
        reason: 'not answered yet',
      );
      gate.complete();
      await container.read(adTripRecheckProvider(_back).future);
      expect(bridge.callCount('currentTrip'), 1);
    });

    test('review round 2 #1: each new followed value reads the snapshot '
        'again; unknown until it answers', () async {
      final bridge = FakeCoreBridge()..active = activeTrip();
      final feed = StreamController<ActiveTripSummary?>.broadcast();
      final container = await containerFor(bridge, feed: feed);
      final sub = container.listen(adTripRecheckProvider(_back), (_, _) {});
      addTearDown(sub.close);
      expect(
        await container.read(adTripRecheckProvider(_back).future),
        TripPresence.active,
      );

      // The trip ends while the slot stays on screen.
      final gate = Completer<void>();
      bridge
        ..active = null
        ..currentTripGate = gate;
      feed.add(_summary);
      await Future<void>.delayed(Duration.zero);
      feed.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(
        recheckedTripPresence(container.read(adTripRecheckProvider(_back))),
        TripPresence.unknown,
        reason: 'reading again: no ad meanwhile',
      );
      gate.complete();
      await Future<void>.delayed(Duration.zero);
      expect(
        await container.read(adTripRecheckProvider(_back).future),
        TripPresence.none,
      );
    });
  });
}
