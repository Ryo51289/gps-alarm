// T42.1 tester, review minor #1: the REAL `activeTripProvider` (not the
// test feed) is paused while a full-screen route covers the shell, and on
// return re-reads the native snapshot asynchronously. Until that snapshot
// answers, the old `AsyncData(null)` must not let the ad slot show while a
// trip is running (ADR-004 QĐ 3).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/app/router/app_routes.dart';
import 'package:napstop/core/trip/trip_providers.dart';
import 'package:napstop/features/home/presentation/widgets/active_trip_card.dart';
import 'package:napstop/features/monetization/data/ad_network_port.dart';
import 'package:napstop/features/monetization/data/fake_purchase_gateway.dart';
import 'package:napstop/features/monetization/data/monetization_flags.dart';
import 'package:napstop/features/monetization/domain/entitlement.dart';
import 'package:napstop/features/monetization/presentation/monetization_providers.dart';
import 'package:napstop/features/monetization/presentation/widgets/house_ad_card.dart';

import '../../../helpers/app_harness.dart';
import '../../../helpers/fake_core_bridge.dart';
import 'monetization_harness.dart';

/// Like `monetizationOverrides`, but `activeTripProvider` is the real one
/// (it reads the [FakeCoreBridge] of the harness).
List<Override> _overridesWithRealTrip() => [
  monetizationUiProvider.overrideWithValue(true),
  adsConfigProvider.overrideWithValue(kHouseOn),
  purchaseGatewayProvider.overrideWithValue(FakePurchaseGateway()),
  proOverrideProvider.overrideWithValue(ProOverride.auto),
  completedTripCountProvider.overrideWith((ref) => Stream.value(1)),
  adNetworkPortProvider.overrideWithValue(NoAdNetwork()),
];

Finder get _house => find.byType(HouseAdCard);

void main() {
  for (final location in [AppRoutes.home, AppRoutes.history]) {
    for (final slowSnapshot in [true, false]) {
      final kind = slowSnapshot ? 'slow snapshot' : 'instant snapshot';
      testWidgets('minor #1 $location, $kind: trip started while covered → '
          'no ad frame on return', (tester) async {
        final bridge = FakeCoreBridge();
        final h = await pumpAppHarness(
          tester,
          bridge: bridge,
          initialLocation: location,
          size: const Size(390, 2400),
          overrides: _overridesWithRealTrip(),
        );
        expect(_house, findsOneWidget, reason: 'banner before the trip');

        // A full-screen route covers the shell (like screens 2→3→4).
        unawaited(h.router.push(AppRoutes.pro));
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.pro);
        expect(
          bridge.hasListener,
          isFalse,
          reason: 'activeTripProvider paused (updates unsubscribed)',
        );

        // The trip starts while covered (its update is missed); the
        // snapshot read on return answers late or at once.
        final gate = Completer<void>();
        bridge.active = activeTrip(tripId: 'covered');
        if (slowSnapshot) {
          bridge.currentTripGate = gate;
        }

        h.router.pop();
        final adFrames = <int>[];
        for (var i = 0; i < 60; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          if (_house.evaluate().isNotEmpty) {
            adFrames.add(i);
          }
        }
        await tester.pumpAndSettle();
        final adAfterSettle = _house.evaluate().isNotEmpty;
        // Records compare List fields by identity, so assert each field.
        final why =
            'a trip runs: the ad slot must stay empty on ${h.location} '
            'until and after the snapshot answers';
        expect(adFrames, isEmpty, reason: why);
        expect(adAfterSettle, isFalse, reason: why);

        if (slowSnapshot) {
          gate.complete();
        }
        await tester.pumpAndSettle();
        expect(_house, findsNothing, reason: 'snapshot says a trip runs');
        if (location == AppRoutes.home) {
          expect(find.byType(ActiveTripCard), findsOneWidget);
        }
      });
    }
  }

  testWidgets('minor #1 control: no trip started while covered → banner '
      'comes back after the snapshot', (tester) async {
    final bridge = FakeCoreBridge();
    final h = await pumpAppHarness(
      tester,
      bridge: bridge,
      size: const Size(390, 2400),
      overrides: _overridesWithRealTrip(),
    );
    expect(_house, findsOneWidget);
    unawaited(h.router.push(AppRoutes.pro));
    await tester.pumpAndSettle();
    h.router.pop();
    await tester.pumpAndSettle();
    expect(_house, findsOneWidget);
  });
}
