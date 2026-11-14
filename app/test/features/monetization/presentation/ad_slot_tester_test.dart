// T42.1 tester: review nit #5 (Flutter a11y guidelines on screen 1 with a
// banner) and risk cases outside the spec table: every trip phase (alarm
// ringing, snoozed, overshot) keeps the slot empty; a broken monetization
// block (store, preferences, trip count) never breaks screen 1 or hides the
// running trip card; Pro never resolved → no ad (fail closed).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/app/router/app_routes.dart';
import 'package:napstop/core/bridge/core_api.g.dart';
import 'package:napstop/core/design/design.dart';
import 'package:napstop/core/trip/trip_providers.dart';
import 'package:napstop/features/home/presentation/widgets/active_trip_card.dart';
import 'package:napstop/features/home/presentation/widgets/readiness_card.dart';
import 'package:napstop/features/monetization/data/ad_network_port.dart';
import 'package:napstop/features/monetization/data/monetization_flags.dart';
import 'package:napstop/features/monetization/domain/ad_decision.dart';
import 'package:napstop/features/monetization/domain/entitlement.dart';
import 'package:napstop/features/monetization/domain/purchase_gateway.dart';
import 'package:napstop/features/monetization/presentation/monetization_providers.dart';
import 'package:napstop/features/monetization/presentation/widgets/house_ad_card.dart';

import '../../../helpers/app_harness.dart';
import '../../../helpers/fake_key_value_store.dart';
import 'monetization_harness.dart';

Finder get _house => find.byType(HouseAdCard);

/// `monetizationOverrides` with any [PurchaseGateway] and trip count stream.
List<Override> _brokenOverrides({
  required PurchaseGateway gateway,
  Stream<int> Function()? completed,
  TripFeed? trips,
}) => [
  monetizationUiProvider.overrideWithValue(true),
  adsConfigProvider.overrideWithValue(kHouseOn),
  purchaseGatewayProvider.overrideWithValue(gateway),
  proOverrideProvider.overrideWithValue(ProOverride.auto),
  completedTripCountProvider.overrideWith(
    (ref) => completed?.call() ?? Stream.value(1),
  ),
  activeTripProvider.overrideWith(
    (ref) => trips?.stream() ?? Stream<ActiveTripSummary?>.value(null),
  ),
  adNetworkPortProvider.overrideWithValue(NoAdNetwork()),
];

/// Breaks every promise of the interface ("never throws").
final class _ThrowingGateway implements PurchaseGateway {
  @override
  Future<ProProduct?> loadProduct() => Future.error(StateError('store'));

  @override
  Future<PurchaseOutcome> buyPro() => Future.error(StateError('store'));

  @override
  Future<RestoreOutcome> restore() => Future.error(StateError('store'));

  @override
  Future<StoreEntitlementResult> queryEntitlement() =>
      Future.error(StateError('store'));
}

/// The store never answers: Pro stays unknown only if the cache is unread.
final class _SilentGateway implements PurchaseGateway {
  final Completer<Never> _never = Completer<Never>();

  @override
  Future<ProProduct?> loadProduct() => _never.future;

  @override
  Future<PurchaseOutcome> buyPro() => _never.future;

  @override
  Future<RestoreOutcome> restore() => _never.future;

  @override
  Future<StoreEntitlementResult> queryEntitlement() => _never.future;
}

void main() {
  group('nit #5: Flutter guidelines, screen 1 with a house banner', () {
    for (final theme in [NapThemeKind.light, NapThemeKind.dark]) {
      testWidgets('${theme.name}: text contrast + tap targets', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpAppHarness(
          tester,
          size: const Size(390, 2400),
          theme: theme,
          overrides: monetizationOverrides(),
        );
        expect(_house, findsOneWidget);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        semantics.dispose();
      });
    }
  });

  group('every running phase keeps the slot empty (screens 1, 11)', () {
    for (final phase in TripPhaseMsg.values.where(
      (p) => p != TripPhaseMsg.ended,
    )) {
      for (final location in [AppRoutes.home, AppRoutes.history]) {
        testWidgets('${phase.name} on $location', (tester) async {
          final trips = TripFeed();
          await pumpAppHarness(
            tester,
            initialLocation: location,
            size: const Size(390, 2400),
            overrides: monetizationOverrides(trips: trips),
          );
          expect(_house, findsOneWidget);
          trips.emit(
            ActiveTripSummary(
              tripId: 'p',
              destinationName: 'Ga Vinh',
              phase: phase,
            ),
          );
          await tester.pumpAndSettle();
          expect(_house, findsNothing);
          // Phase changes inside the same trip (e.g. alarm → snoozed).
          trips.emit(
            const ActiveTripSummary(
              tripId: 'p',
              destinationName: 'Ga Vinh',
              phase: TripPhaseMsg.alarming,
            ),
          );
          await tester.pump();
          expect(_house, findsNothing);
        });
      }
    }
  });

  group('a broken monetization block never breaks screen 1', () {
    testWidgets('store throws, preferences throw, trip count errors', (
      tester,
    ) async {
      final kv = FakeKeyValueStore()..error = StateError('disk');
      final trips = TripFeed();
      await pumpAppHarness(
        tester,
        size: const Size(390, 2400),
        keyValueStore: kv,
        overrides: _brokenOverrides(
          gateway: _ThrowingGateway(),
          trips: trips,
          completed: () => Stream<int>.error(StateError('db')),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(ReadinessCard), findsOneWidget);
      expect(_house, findsNothing, reason: 'trip count unknown → tooEarly');
      trips.emit(kRunningTrip);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(ActiveTripCard), findsOneWidget);
    });

    testWidgets('store throws: entitlement falls back to the cache', (
      tester,
    ) async {
      final h = await pumpAppHarness(
        tester,
        size: const Size(390, 2400),
        keyValueStore: FakeKeyValueStore({
          kProEntitlementKey: 'pro=1;verifiedAt=1;v=1',
        }),
        overrides: _brokenOverrides(gateway: _ThrowingGateway()),
      );
      expect(tester.takeException(), isNull);
      expect(h.read(entitlementProvider).status, ProStatus.pro);
      expect(_house, findsNothing);
    });

    testWidgets('store never answers, no cache: free from the cache, and '
        'a silent store does not make the slot throw', (tester) async {
      final h = await pumpAppHarness(
        tester,
        size: const Size(390, 2400),
        overrides: _brokenOverrides(gateway: _SilentGateway()),
      );
      expect(tester.takeException(), isNull);
      // D8: an empty cache means free; the house banner needs a product,
      // which a silent store never gives → no creative.
      expect(h.read(entitlementProvider).status, ProStatus.free);
      expect(_house, findsNothing);
    });
  });
}
