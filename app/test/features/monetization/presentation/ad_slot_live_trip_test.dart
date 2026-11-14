// T42.1 round 3 (review round 2 #1-#3): the trip recheck of an ad slot
// follows the live trip for the whole showing, runs on mount too, and is
// never read with D1 off.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/app/router/app_routes.dart';
import 'package:napstop/core/bridge/core_api.g.dart';
import 'package:napstop/core/trip/trip_providers.dart';
import 'package:napstop/features/monetization/data/ad_network_port.dart';
import 'package:napstop/features/monetization/data/fake_purchase_gateway.dart';
import 'package:napstop/features/monetization/data/monetization_flags.dart';
import 'package:napstop/features/monetization/domain/entitlement.dart';
import 'package:napstop/features/monetization/presentation/monetization_providers.dart';
import 'package:napstop/features/monetization/presentation/widgets/house_ad_card.dart';

import '../../../helpers/app_harness.dart';
import '../../../helpers/fake_core_bridge.dart';
import 'monetization_harness.dart';

/// D1 on (unless [monetization] is false), house banner allowed; the REAL
/// `activeTripProvider` reads the [FakeCoreBridge] unless [stale] is given.
List<Override> _overrides({
  bool monetization = true,
  Stream<ActiveTripSummary?> Function()? stale,
}) => [
  monetizationUiProvider.overrideWithValue(monetization),
  adsConfigProvider.overrideWithValue(kHouseOn),
  purchaseGatewayProvider.overrideWithValue(FakePurchaseGateway()),
  proOverrideProvider.overrideWithValue(ProOverride.auto),
  completedTripCountProvider.overrideWith((ref) => Stream.value(1)),
  adNetworkPortProvider.overrideWithValue(NoAdNetwork()),
  if (stale != null) activeTripProvider.overrideWith((ref) => stale()),
];

Finder get _house => find.byType(HouseAdCard);

/// Frames (of [count]) in which the house banner was on screen.
Future<List<int>> _adFrames(WidgetTester tester, {int count = 60}) async {
  final frames = <int>[];
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 16));
    if (_house.evaluate().isNotEmpty) {
      frames.add(i);
    }
  }
  return frames;
}

Future<void> _coverAndReturn(WidgetTester tester, AppHarness h) async {
  unawaited(h.router.push(AppRoutes.pro));
  await tester.pumpAndSettle();
  h.router.pop();
  await tester.pumpAndSettle();
}

void main() {
  for (final location in [AppRoutes.home, AppRoutes.history]) {
    for (final returned in [false, true]) {
      final when = returned ? 'after a return on screen' : 'first showing';
      for (final ended in ['TripEnded', 'state ended']) {
        testWidgets('#1 $location, $when: the trip ends live ($ended) → '
            'the slot comes back', (tester) async {
          final bridge = FakeCoreBridge()..active = activeTrip();
          final h = await pumpAppHarness(
            tester,
            bridge: bridge,
            initialLocation: location,
            size: const Size(390, 2400),
            overrides: _overrides(),
          );
          expect(_house, findsNothing, reason: 'a trip runs');
          if (returned) {
            await _coverAndReturn(tester, h);
            expect(h.location, location);
            expect(_house, findsNothing, reason: 'recheck: a trip runs');
          }

          // The trip ends outside Flutter routes (native alarm screen,
          // notification "Dừng", arrival): no TickerMode change.
          bridge
            ..active = null
            ..emit(
              ended == 'TripEnded'
                  ? tripEnded()
                  : TripStateUpdateMsg(
                      state: tripState(phase: TripPhaseMsg.ended),
                    ),
            );
          await tester.pumpAndSettle();
          expect(h.location, location);
          expect(_house, findsOneWidget, reason: 'M02: the trip ended');
        });
      }

      testWidgets('#1 $location, $when: the trip keeps running (updates '
          'arrive) → never an ad frame', (tester) async {
        final bridge = FakeCoreBridge()..active = activeTrip();
        final h = await pumpAppHarness(
          tester,
          bridge: bridge,
          initialLocation: location,
          size: const Size(390, 2400),
          overrides: _overrides(),
        );
        if (returned) {
          await _coverAndReturn(tester, h);
        }
        final frames = <int>[];
        for (final phase in [
          TripPhaseMsg.acquiring,
          TripPhaseMsg.tracking,
          TripPhaseMsg.snoozed,
        ]) {
          bridge
            ..active = activeTrip(phase: phase)
            ..emit(TripStateUpdateMsg(state: tripState(phase: phase)));
          frames.addAll(await _adFrames(tester, count: 20));
        }
        await tester.pumpAndSettle();
        expect(frames, isEmpty, reason: 'a trip runs on ${h.location}');
        expect(_house, findsNothing);
      });
    }

    testWidgets('#2 $location: a slot mounted while the followed trip value '
        'is stale ("no trip") never shows an ad', (tester) async {
      final bridge = FakeCoreBridge()..active = activeTrip();
      await pumpAppHarness(
        tester,
        bridge: bridge,
        initialLocation: location,
        size: const Size(390, 2400),
        // The followed value says "no trip" while the native side runs one
        // (like a slot remounted on return before the re-read answers).
        overrides: _overrides(
          stale: () => Stream<ActiveTripSummary?>.value(null),
        ),
        settle: false,
      );
      final frames = await _adFrames(tester);
      await tester.pumpAndSettle();
      expect(frames, isEmpty);
      expect(_house, findsNothing);
      expect(bridge.callCount('currentTrip'), greaterThan(0));
    });
  }

  testWidgets('#2 control: stale "no trip" and no native trip → the banner '
      'shows once the mount recheck answers', (tester) async {
    await pumpAppHarness(
      tester,
      size: const Size(390, 2400),
      overrides: _overrides(
        stale: () => Stream<ActiveTripSummary?>.value(null),
      ),
    );
    expect(_house, findsOneWidget);
  });

  Future<int> extraReadsOnReturn(
    WidgetTester tester, {
    required bool monetization,
  }) async {
    final bridge = FakeCoreBridge();
    final h = await pumpAppHarness(
      tester,
      bridge: bridge,
      size: const Size(390, 2400),
      overrides: _overrides(monetization: monetization),
    );
    final before = bridge.callCount('currentTrip');
    await _coverAndReturn(tester, h);
    await _coverAndReturn(tester, h);
    return bridge.callCount('currentTrip') - before;
  }

  testWidgets('#3 D1 off: returning to screen 1 reads the trip snapshot only '
      'for activeTripProvider (once per return), never for the ad slot', (
    tester,
  ) async {
    final off = await extraReadsOnReturn(tester, monetization: false);
    expect(off, 2, reason: 'one activeTripProvider re-read per return');
  });

  testWidgets('#3 control: D1 on adds one recheck read per return', (
    tester,
  ) async {
    final on = await extraReadsOnReturn(tester, monetization: true);
    expect(on, 4);
  });
}
