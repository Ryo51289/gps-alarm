// T42.1 step D: flags, consent store + provider, gateways, ad network port.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/app/flavor.dart';
import 'package:napstop/core/storage/shared_preferences_key_value_store.dart';
import 'package:napstop/features/monetization/data/ad_network_port.dart';
import 'package:napstop/features/monetization/data/ads_consent_store.dart';
import 'package:napstop/features/monetization/data/fake_purchase_gateway.dart';
import 'package:napstop/features/monetization/data/monetization_flags.dart';
import 'package:napstop/features/monetization/data/unavailable_purchase_gateway.dart';
import 'package:napstop/features/monetization/domain/ads_consent.dart';
import 'package:napstop/features/monetization/domain/entitlement.dart';
import 'package:napstop/features/monetization/domain/purchase_gateway.dart';
import 'package:napstop/features/monetization/presentation/monetization_providers.dart';

import '../../../helpers/fake_key_value_store.dart';

void main() {
  group('D1 flag', () {
    test('only "on" in the dev flavor', () {
      expect(MonetizationUi.parse('on'), MonetizationUi.on);
      expect(MonetizationUi.parse('ON'), MonetizationUi.off);
      expect(MonetizationUi.parse(null), MonetizationUi.off);
      expect(
        monetizationUiEnabledFor(raw: 'on', flavor: AppFlavor.dev),
        isTrue,
      );
      expect(
        monetizationUiEnabledFor(raw: 'on', flavor: AppFlavor.prod),
        isFalse,
      );
      expect(monetizationUiEnabledFor(raw: '', flavor: AppFlavor.dev), isFalse);
    });

    test('this build follows its dart-define', () {
      expect(
        kMonetizationUiEnabled,
        kMonetizationDefine == 'on' && AppFlavor.current == AppFlavor.dev,
      );
    });
  });

  group('AdsConsentStore', () {
    test('read/write one key', () async {
      final kv = FakeKeyValueStore();
      final store = AdsConsentStore(kv);
      expect(await store.read(), AdsConsent.initial);
      const c = AdsConsent(choice: AdsConsentChoice.denied, version: 1);
      await store.write(c);
      expect(kv.values, {'ads.consent': 'choice=denied;version=1'});
      expect(await store.read(), c);
    });

    test('read error → initial; write error propagates', () async {
      final kv = FakeKeyValueStore()..error = StateError('io');
      final store = AdsConsentStore(kv);
      expect(await store.read(), AdsConsent.initial);
      await expectLater(
        store.write(AdsConsent.initial),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('adsConsentProvider', () {
    test('set stores the current text version', () async {
      final kv = FakeKeyValueStore();
      final c = ProviderContainer.test(
        overrides: [keyValueStoreProvider.overrideWithValue(kv)],
      );
      expect(await c.read(adsConsentProvider.future), AdsConsent.initial);
      await c.read(adsConsentProvider.notifier).set(AdsConsentChoice.granted);
      expect(kv.values['ads.consent'], 'choice=granted;version=1');
      expect(
        c.read(adsConsentProvider).value,
        const AdsConsent(
          choice: AdsConsentChoice.granted,
          version: kAdsConsentTextVersion,
        ),
      );
    });

    test('write failure keeps the state and throws', () async {
      final kv = FakeKeyValueStore({'ads.consent': 'choice=denied;version=1'});
      final c = ProviderContainer.test(
        overrides: [keyValueStoreProvider.overrideWithValue(kv)],
      );
      final before = await c.read(adsConsentProvider.future);
      kv.error = StateError('io');
      await expectLater(
        c.read(adsConsentProvider.notifier).set(AdsConsentChoice.granted),
        throwsA(isA<AdsConsentWriteFailed>()),
      );
      expect(c.read(adsConsentProvider).value, before);
    });
  });

  group('gateways', () {
    test('Unavailable answers nothing', () async {
      const g = UnavailablePurchaseGateway();
      expect(await g.loadProduct(), isNull);
      expect(await g.buyPro(), PurchaseOutcome.unavailable);
      expect(await g.restore(), RestoreOutcome.failed);
      expect(await g.queryEntitlement(), const StoreUnavailable());
    });

    test('Fake: product, owned state in memory', () async {
      final g = FakePurchaseGateway();
      final p = (await g.loadProduct())!;
      expect(p.id, kProProductId);
      expect(p.displayPrice, '79.000 ₫');
      expect(p.familyShareable, isTrue);
      expect(p.toString(), isNot(contains('79')));
      expect(await g.queryEntitlement(), const StoreNotOwned());
      expect(await g.restore(), RestoreOutcome.nothingFound);
      expect(await g.buyPro(), PurchaseOutcome.success);
      expect(
        await g.queryEntitlement(),
        const StoreOwned(ProOwnership.purchased),
      );
      expect(await g.restore(), RestoreOutcome.restored);
    });

    test('Fake scenarios', () async {
      expect(
        await FakePurchaseGateway.fromScenario('cancel').buyPro(),
        PurchaseOutcome.cancelled,
      );
      expect(
        await FakePurchaseGateway.fromScenario('pending').buyPro(),
        PurchaseOutcome.pending,
      );
      final fail = FakePurchaseGateway.fromScenario('fail');
      expect(await fail.buyPro(), PurchaseOutcome.failed);
      expect(await fail.restore(), RestoreOutcome.failed);
      final none = FakePurchaseGateway.fromScenario('unavailable');
      expect(await none.loadProduct(), isNull);
      expect(await none.queryEntitlement(), const StoreUnavailable());
      final ok = FakePurchaseGateway.fromScenario('');
      expect(await ok.restore(), RestoreOutcome.restored);
      expect(await ok.buyPro(), PurchaseOutcome.success);
    });

    test('provider: fake only with D1', () {
      for (final on in [true, false]) {
        final c = ProviderContainer.test(
          overrides: [monetizationUiProvider.overrideWithValue(on)],
        );
        expect(
          c.read(purchaseGatewayProvider),
          on ? isA<FakePurchaseGateway>() : isA<UnavailablePurchaseGateway>(),
        );
      }
    });
  });

  group('AdNetworkPort', () {
    test('none, fake, fake failing', () {
      expect(NoAdNetwork().available, isFalse);
      expect(NoAdNetwork().failed.value, isFalse);
      expect(FakeAdNetwork.fromDefine('on')!.failed.value, isFalse);
      expect(FakeAdNetwork.fromDefine('fail')!.failed.value, isTrue);
      expect(FakeAdNetwork.fromDefine(''), isNull);
      final f = FakeAdNetwork()..fail();
      expect(f.failed.value, isTrue);
      expect(f.available, isTrue);
    });

    test('provider: no SDK without D1', () {
      final c = ProviderContainer.test(
        overrides: [monetizationUiProvider.overrideWithValue(false)],
      );
      expect(c.read(adNetworkPortProvider).available, isFalse);
    });
  });
}
