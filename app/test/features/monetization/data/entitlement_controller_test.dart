// T42.1 U19-U23: EntitlementController (cache + fake store + KV).
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/app/clock.dart';
import 'package:napstop/core/storage/key_value_store.dart';
import 'package:napstop/core/storage/shared_preferences_key_value_store.dart';
import 'package:napstop/features/monetization/data/fake_purchase_gateway.dart';
import 'package:napstop/features/monetization/domain/ad_decision.dart';
import 'package:napstop/features/monetization/domain/entitlement.dart';
import 'package:napstop/features/monetization/domain/purchase_gateway.dart';
import 'package:napstop/features/monetization/presentation/monetization_providers.dart';

import '../../../helpers/fake_key_value_store.dart';

final DateTime _now = DateTime.utc(2026, 11, 14, 8);

const String _cachedPro = 'pro=1;verifiedAt=1;v=1';

ProviderContainer _container(FakePurchaseGateway gateway, KeyValueStore kv) {
  // Listened to: keeps the notifier alive.
  return ProviderContainer.test(
    overrides: [
      purchaseGatewayProvider.overrideWithValue(gateway),
      keyValueStoreProvider.overrideWithValue(kv),
      proOverrideProvider.overrideWithValue(ProOverride.auto),
      clockProvider.overrideWithValue(() => _now),
    ],
  )..listen(entitlementProvider, (_, _) {});
}

/// Lets queued microtasks and zero timers run.
Future<void> _settle() => pumpEventQueue();

void _resume(TestWidgetsFlutterBinding binding) {
  binding
    ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
    ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
}

/// A KV store whose writes always fail.
class _FailingWrites extends FakeKeyValueStore {
  @override
  Future<void> setString(String key, String value) =>
      Future.error(StateError('disk full'));
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  test('starts unknown, then cache, then store', () async {
    final gateway = FakePurchaseGateway()..queryGate = Completer<void>();
    final kv = FakeKeyValueStore({kProEntitlementKey: _cachedPro});
    final c = _container(gateway, kv);
    expect(c.read(entitlementProvider), Entitlement.unknown);
    await _settle();
    expect(c.read(entitlementProvider).status, ProStatus.pro, reason: 'cache');
    gateway.queryGate!.complete();
    await _settle();
    expect(c.read(entitlementProvider).status, ProStatus.free, reason: 'store');
  });

  test('U19 cache pro + store unavailable → pro, cache unchanged', () async {
    final gateway = FakePurchaseGateway(entitlement: const StoreUnavailable());
    final kv = FakeKeyValueStore({kProEntitlementKey: _cachedPro});
    final c = _container(gateway, kv);
    await _settle();
    expect(c.read(entitlementProvider).status, ProStatus.pro);
    expect(kv.values[kProEntitlementKey], _cachedPro);
    expect(gateway.queryCalls, 1);
  });

  test('U20 cache pro + store not owned → free, cache pro=0', () async {
    final gateway = FakePurchaseGateway();
    final kv = FakeKeyValueStore({kProEntitlementKey: _cachedPro});
    final c = _container(gateway, kv);
    await _settle();
    expect(c.read(entitlementProvider).status, ProStatus.free);
    expect(
      kv.values[kProEntitlementKey],
      'pro=0;verifiedAt=${_now.millisecondsSinceEpoch};v=1',
    );
  });

  test('U21 buy success → pro + cache; restore never called', () async {
    final gateway = FakePurchaseGateway();
    final kv = FakeKeyValueStore();
    final c = _container(gateway, kv);
    await _settle();
    expect(c.read(entitlementProvider).status, ProStatus.free);

    final outcome = await c.read(entitlementProvider.notifier).buy();
    expect(outcome, PurchaseOutcome.success);
    expect(c.read(entitlementProvider).status, ProStatus.pro);
    expect(
      kv.values[kProEntitlementKey],
      'pro=1;verifiedAt=${_now.millisecondsSinceEpoch};v=1',
    );
    _resume(binding);
    await _settle();
    expect(c.read(entitlementProvider).status, ProStatus.pro);
    expect(gateway.restoreCalls, 0);

    expect(
      await c.read(entitlementProvider.notifier).restore(),
      RestoreOutcome.restored,
    );
    expect(gateway.restoreCalls, 1);
  });

  test('buy pending / cancelled; restore nothing found', () async {
    final gateway = FakePurchaseGateway(buyResult: PurchaseOutcome.pending);
    final c = _container(gateway, FakeKeyValueStore());
    await _settle();
    final notifier = c.read(entitlementProvider.notifier);
    expect(await notifier.buy(), PurchaseOutcome.pending);
    expect(c.read(entitlementProvider).pending, isTrue);
    expect(c.read(entitlementProvider).status, ProStatus.free);
    gateway.buyResult = PurchaseOutcome.cancelled;
    expect(await notifier.buy(), PurchaseOutcome.cancelled);
    expect(await notifier.restore(), RestoreOutcome.nothingFound);
    expect(c.read(entitlementProvider).status, ProStatus.free);
  });

  test('U22 resume → one more query; two quick resumes → one', () async {
    final gateway = FakePurchaseGateway();
    final c = _container(gateway, FakeKeyValueStore());
    await _settle();
    expect(gateway.queryCalls, 1);

    _resume(binding);
    await _settle();
    expect(gateway.queryCalls, 2);

    gateway.queryGate = Completer<void>();
    _resume(binding);
    await _settle();
    _resume(binding);
    await _settle();
    expect(gateway.queryCalls, 3, reason: 'second resume waits for the first');
    gateway.queryGate!.complete();
    await _settle();
    expect(gateway.queryCalls, 3);
    expect(c.read(entitlementProvider).status, ProStatus.free);
  });

  test('U23 cache write fails → still pro, no throw', () async {
    final gateway = FakePurchaseGateway(
      entitlement: const StoreOwned(ProOwnership.familyShared),
    );
    final c = _container(gateway, _FailingWrites());
    await _settle();
    final e = c.read(entitlementProvider);
    expect(e.status, ProStatus.pro);
    expect(e.ownership, ProOwnership.familyShared);
    expect(await c.read(entitlementProvider.notifier).buy(), isNotNull);
    expect(c.read(entitlementProvider).status, ProStatus.pro);
  });

  test('dev override on/off applies after the store', () async {
    for (final (override, expected) in [
      (ProOverride.on, ProStatus.pro),
      (ProOverride.off, ProStatus.free),
    ]) {
      final kv = FakeKeyValueStore();
      final c = ProviderContainer.test(
        overrides: [
          purchaseGatewayProvider.overrideWithValue(
            FakePurchaseGateway(
              entitlement: override == ProOverride.off
                  ? const StoreOwned(ProOwnership.purchased)
                  : const StoreNotOwned(),
            ),
          ),
          keyValueStoreProvider.overrideWithValue(kv),
          proOverrideProvider.overrideWithValue(override),
        ],
      )..listen(entitlementProvider, (_, _) {});
      await _settle();
      expect(c.read(entitlementProvider).status, expected);
      // The cache keeps the store's answer, not the override.
      expect(
        kv.values[kProEntitlementKey],
        startsWith(override == ProOverride.off ? 'pro=1' : 'pro=0'),
      );
    }
  });
}
