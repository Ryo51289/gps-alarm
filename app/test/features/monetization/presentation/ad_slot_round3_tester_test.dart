// T42.1 tester, lần 2 (after review rounds 2-3): gaps around the per-showing
// trip recheck of the ad slot, with the REAL `activeTripProvider` reading a
// FakeCoreBridge (ADR-004 QĐ 3: never an ad while a trip may run).
//
// - phase changes on screen 1 / 11 while the snapshot answers late or fails;
// - back-to-back trips: the end of trip X reaches Dart while native already
//   runs trip Y (the followed value says "no trip", the snapshot does not);
// - a trip that ends while a route covers the shell → banner back on return;
// - screen 11 with a long list: slot scrolled away and back, with and
//   without a trip started / ended meanwhile;
// - screen 11: the slot remounted at a new index in the frame it returns on
//   screen (the history grew while covered) never shares a stale recheck.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/app/router/app_routes.dart';
import 'package:napstop/core/bridge/core_api.g.dart';
import 'package:napstop/core/trip/trip_providers.dart';
import 'package:napstop/features/history/presentation/history_providers.dart';
import 'package:napstop/features/monetization/data/ad_network_port.dart';
import 'package:napstop/features/monetization/data/fake_purchase_gateway.dart';
import 'package:napstop/features/monetization/data/monetization_flags.dart';
import 'package:napstop/features/monetization/domain/entitlement.dart';
import 'package:napstop/features/monetization/presentation/monetization_providers.dart';
import 'package:napstop/features/monetization/presentation/widgets/ad_slot.dart';
import 'package:napstop/features/monetization/presentation/widgets/house_ad_card.dart';

import '../../../helpers/app_harness.dart';
import '../../../helpers/fake_core_bridge.dart';
import '../../../helpers/trip_fixtures.dart';
import 'monetization_harness.dart';

/// D1 on, house banner allowed, the REAL `activeTripProvider`.
List<Override> _overrides() => [
  monetizationUiProvider.overrideWithValue(true),
  adsConfigProvider.overrideWithValue(kHouseOn),
  purchaseGatewayProvider.overrideWithValue(FakePurchaseGateway()),
  proOverrideProvider.overrideWithValue(ProOverride.auto),
  completedTripCountProvider.overrideWith((ref) => Stream.value(1)),
  adNetworkPortProvider.overrideWithValue(NoAdNetwork()),
];

Finder get _house => find.byType(HouseAdCard);

/// Frames (of [count], 16 ms each) in which the house banner was built.
Future<List<int>> _adFrames(WidgetTester tester, {int count = 30}) async {
  final frames = <int>[];
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 16));
    if (_house.evaluate().isNotEmpty) {
      frames.add(i);
    }
  }
  return frames;
}

/// [n] finished trips in the database (newest first by start time).
Future<void> _seedTrips(ProviderContainer c, int n, {int from = 0}) async {
  final repo = c.read(tripsRepositoryProvider);
  for (var i = from; i < from + n; i++) {
    final id = 'h$i';
    await repo.insertStarted(
      sampleRecord(id: id, startedAtMs: 1700000000000 + i * 3600000),
    );
    await repo.applyFinished(finishedTrip(id));
  }
}

void main() {
  group('phase changes with D1 on', () {
    for (final location in [AppRoutes.home, AppRoutes.history]) {
      for (final mode in ['slow snapshot', 'failing snapshot']) {
        testWidgets('$location, $mode: tracking ↔ snoozed ↔ alarming ↔ '
            'overshot → never an ad frame', (tester) async {
          final bridge = FakeCoreBridge()..active = activeTrip();
          final h = await pumpAppHarness(
            tester,
            bridge: bridge,
            initialLocation: location,
            size: const Size(390, 2400),
            overrides: _overrides(),
          );
          expect(_house, findsNothing, reason: 'a trip runs');

          // Every re-read from now on answers late (or fails): the slot can
          // only rely on the followed value and "unknown".
          final gate = Completer<void>();
          bridge.currentTripGate = gate;
          if (mode == 'failing snapshot') {
            bridge.currentTripError = StateError('bridge down');
          }
          final frames = <int>[];
          for (final phase in [
            TripPhaseMsg.tracking,
            TripPhaseMsg.snoozed,
            TripPhaseMsg.tracking,
            TripPhaseMsg.alarming,
            TripPhaseMsg.snoozed,
            TripPhaseMsg.alarming,
            TripPhaseMsg.overshot,
          ]) {
            bridge
              ..active = activeTrip(phase: phase)
              ..emit(TripStateUpdateMsg(state: tripState(phase: phase)));
            frames.addAll(await _adFrames(tester, count: 10));
          }
          gate.complete();
          frames.addAll(await _adFrames(tester));
          await tester.pumpAndSettle();
          expect(frames, isEmpty, reason: 'a trip runs on ${h.location}');
          expect(_house, findsNothing);
          expect(h.location, location);
        });
      }
    }

    testWidgets('trip starts while screen 1 shows the banner, snapshot slow → '
        'banner gone within one frame (W02 with the real provider)', (
      tester,
    ) async {
      final bridge = FakeCoreBridge();
      await pumpAppHarness(
        tester,
        bridge: bridge,
        size: const Size(390, 2400),
        overrides: _overrides(),
      );
      expect(_house, findsOneWidget);
      // The state update of a new trip makes the stream read the snapshot;
      // it answers at once here, the recheck of the slot is the slow one.
      bridge
        ..active = activeTrip()
        ..emit(TripStateUpdateMsg(state: tripState()));
      await tester.pump();
      final gate = Completer<void>();
      bridge.currentTripGate = gate;
      final frames = await _adFrames(tester);
      gate.complete();
      frames.addAll(await _adFrames(tester));
      expect(frames, isEmpty);
      expect(_house, findsNothing);
    });
  });

  group('back-to-back trips', () {
    for (final location in [AppRoutes.home, AppRoutes.history]) {
      for (final ending in ['TripEnded', 'state ended']) {
        testWidgets('$location, $ending of trip X arrives while native '
            'already runs trip Y → never an ad frame', (tester) async {
          final bridge = FakeCoreBridge()..active = activeTrip(tripId: 'x');
          final h = await pumpAppHarness(
            tester,
            bridge: bridge,
            initialLocation: location,
            size: const Size(390, 2400),
            overrides: _overrides(),
          );
          expect(_house, findsNothing);

          // X ends and Y starts at once (next leg); the end of X reaches
          // Dart first, the start of Y later.
          bridge
            ..active = activeTrip(tripId: 'y')
            ..emit(
              ending == 'TripEnded'
                  ? tripEnded(tripId: 'x')
                  : TripStateUpdateMsg(
                      state: tripState(tripId: 'x', phase: TripPhaseMsg.ended),
                    ),
            );
          final frames = await _adFrames(tester);
          bridge.emit(TripStateUpdateMsg(state: tripState(tripId: 'y')));
          frames.addAll(await _adFrames(tester));
          await tester.pumpAndSettle();
          expect(
            frames,
            isEmpty,
            reason:
                'the followed value said "no trip" for a moment, but '
                'native runs Y: the slot must check the snapshot',
          );
          expect(_house, findsNothing);
          expect(h.location, location);
        });
      }
    }
  });

  group('trip ends while covered', () {
    for (final location in [AppRoutes.home, AppRoutes.history]) {
      testWidgets('$location: trip ends while a route covers the shell → '
          'banner back after the return (M02)', (tester) async {
        final bridge = FakeCoreBridge()..active = activeTrip();
        final h = await pumpAppHarness(
          tester,
          bridge: bridge,
          initialLocation: location,
          size: const Size(390, 2400),
          overrides: _overrides(),
        );
        expect(_house, findsNothing);
        unawaited(h.router.push(AppRoutes.pro));
        await tester.pumpAndSettle();
        expect(bridge.hasListener, isFalse);
        // Ended while covered: the update is missed, only snapshots tell.
        bridge.active = null;
        h.router.pop();
        await tester.pumpAndSettle();
        expect(h.location, location);
        expect(_house, findsOneWidget, reason: 'M02: no trip any more');
      });
    }
  });

  group('screen 11, long list: scroll away and back', () {
    Future<AppHarness> pumpLong(WidgetTester tester, FakeCoreBridge bridge) =>
        pumpAppHarness(
          tester,
          bridge: bridge,
          initialLocation: AppRoutes.history,
          overrides: _overrides(),
          seed: (c) => _seedTrips(c, 30),
        );

    // A lazy list only knows its extent once laid out: drag in steps.
    Future<void> toEnd(WidgetTester tester) async {
      for (var i = 0; i < 15; i++) {
        await tester.drag(find.byType(ListView), const Offset(0, -3000));
        await tester.pumpAndSettle();
      }
    }

    Future<void> toTop(WidgetTester tester) async {
      for (var i = 0; i < 15; i++) {
        await tester.drag(find.byType(ListView), const Offset(0, 3000));
        await tester.pumpAndSettle();
      }
    }

    testWidgets('no trip: the slot is disposed off screen and the banner '
        'comes back each time it scrolls into view', (tester) async {
      final bridge = FakeCoreBridge();
      await pumpLong(tester, bridge);
      expect(find.byType(AdSlot), findsNothing, reason: 'beyond the cache');
      for (var round = 0; round < 3; round++) {
        await toEnd(tester);
        await tester.pumpAndSettle();
        expect(_house, findsOneWidget, reason: 'round $round: at the end');
        expect(tester.getRect(_house).bottom, lessThanOrEqualTo(844));
        await toTop(tester);
        await tester.pumpAndSettle();
        expect(find.byType(AdSlot), findsNothing, reason: 'disposed');
      }
    });

    testWidgets('no trip: the banner is built before it scrolls into view '
        '(cache extent) — no late pop-in in the frames it is visible', (
      tester,
    ) async {
      final bridge = FakeCoreBridge();
      await pumpLong(tester, bridge);
      await toEnd(tester);
      await tester.pumpAndSettle();
      await toTop(tester);
      await tester.pumpAndSettle();
      // Scroll back to the end slowly (fling-free) and record, per frame,
      // whether the slot area is inside the viewport without a banner.
      final gesture = await tester.startGesture(const Offset(195, 700));
      final popIn = <int>[];
      var visibleFrames = 0;
      for (var i = 0; i < 200; i++) {
        await gesture.moveBy(const Offset(0, -60));
        await tester.pump(const Duration(milliseconds: 16));
        final slot = find.byType(AdSlot);
        if (slot.evaluate().isEmpty) {
          continue;
        }
        final rect = tester.getRect(slot);
        final visible = rect.top < 844 && rect.bottom > 0;
        if (visible) {
          visibleFrames++;
        }
        if (visible && rect.height == 0 && _house.evaluate().isEmpty) {
          popIn.add(i);
        }
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_house, findsOneWidget);
      expect(visibleFrames, greaterThan(0), reason: 'the slot came into view');
      expect(popIn, isEmpty, reason: 'empty slot visible before the banner');
    });

    testWidgets('trip started while the slot was off screen, snapshot slow → '
        'scrolling back never shows an ad', (tester) async {
      final bridge = FakeCoreBridge();
      final h = await pumpLong(tester, bridge);
      await toEnd(tester);
      await tester.pumpAndSettle();
      expect(_house, findsOneWidget);
      await toTop(tester);
      await tester.pumpAndSettle();

      bridge
        ..active = activeTrip()
        ..emit(TripStateUpdateMsg(state: tripState()));
      await tester.pumpAndSettle();
      expect(h.read(activeTripProvider).value, isNotNull);
      final gate = Completer<void>();
      bridge.currentTripGate = gate;

      final gesture = await tester.startGesture(const Offset(195, 700));
      final frames = <int>[];
      for (var i = 0; i < 200; i++) {
        await gesture.moveBy(const Offset(0, -60));
        await tester.pump(const Duration(milliseconds: 16));
        if (_house.evaluate().isNotEmpty) {
          frames.add(i);
        }
      }
      await gesture.up();
      gate.complete();
      frames.addAll(await _adFrames(tester));
      await tester.pumpAndSettle();
      expect(find.byType(AdSlot), findsOneWidget, reason: 'at the end');
      expect(frames, isEmpty);
      expect(_house, findsNothing);
    });

    testWidgets('trip ended while the slot was off screen → banner back when '
        'scrolled into view', (tester) async {
      final bridge = FakeCoreBridge()..active = activeTrip();
      await pumpLong(tester, bridge);
      await toEnd(tester);
      await tester.pumpAndSettle();
      expect(find.byType(AdSlot), findsOneWidget);
      expect(_house, findsNothing, reason: 'a trip runs');
      await toTop(tester);
      await tester.pumpAndSettle();
      bridge
        ..active = null
        ..emit(tripEnded());
      await tester.pumpAndSettle();
      await toEnd(tester);
      await tester.pumpAndSettle();
      expect(_house, findsOneWidget);
    });
  });

  group('screen 11: slot remounted in the frame it returns on screen', () {
    for (final keepHistoryAlive in [false, true]) {
      final how = keepHistoryAlive
          ? 'history followed while covered'
          : 'history paused while covered';
      testWidgets('$how: list grows + trip starts while covered, snapshot '
          'slow → no ad frame at the new index', (tester) async {
        final bridge = FakeCoreBridge();
        final h = await pumpAppHarness(
          tester,
          bridge: bridge,
          initialLocation: AppRoutes.history,
          size: const Size(390, 2400),
          overrides: _overrides(),
          seed: (c) => _seedTrips(c, 2),
        );
        expect(_house, findsOneWidget, reason: 'no trip yet');
        if (keepHistoryAlive) {
          // Something else follows the history (like a background sync
          // listener): it changes while the screen is covered, so the
          // screen rebuilds in the very frame it is uncovered.
          final sub = h.container.listen(historyProvider, (_, _) {});
          addTearDown(sub.close);
        }
        final slotBefore = tester.element(find.byType(AdSlot));

        unawaited(h.router.push(AppRoutes.pro));
        await tester.pumpAndSettle();
        // While covered: a trip starts (missed) and its row is added.
        bridge.active = activeTrip(tripId: 'h9');
        await h.db.transaction(() async {
          await h
              .read(tripsRepositoryProvider)
              .insertStarted(
                sampleRecord(
                  id: 'h9',
                  startedAtMs: 1700000000000 + 9 * 3600000,
                ),
              );
        });
        await tester.pump();
        final gate = Completer<void>();
        bridge.currentTripGate = gate;

        h.router.pop();
        final frames = <int>[];
        var remounted = false;
        for (var i = 0; i < 60; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          if (_house.evaluate().isNotEmpty) {
            frames.add(i);
          }
          final slots = find.byType(AdSlot).evaluate();
          if (slots.isNotEmpty && !identical(slots.first, slotBefore)) {
            remounted = true;
          }
        }
        expect(remounted, isTrue, reason: 'the slot moved to a new index');
        expect(frames, isEmpty, reason: 'a trip runs (snapshot pending)');
        gate.complete();
        await tester.pumpAndSettle();
        expect(_house, findsNothing, reason: 'snapshot: a trip runs');
      });
    }
  });
}
