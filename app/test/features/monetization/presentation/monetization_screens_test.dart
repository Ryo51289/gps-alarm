// T42.1 W11 (screen 12 with D1 on/off), W12 (default build shows nothing),
// W14 (ARB keys of T42.1).
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/app/router/app_routes.dart';
import 'package:napstop/core/design/design.dart';
import 'package:napstop/features/monetization/data/fake_purchase_gateway.dart';
import 'package:napstop/features/monetization/data/monetization_flags.dart';
import 'package:napstop/features/monetization/domain/entitlement.dart';
import 'package:napstop/features/monetization/presentation/widgets/ad_consent_card.dart';
import 'package:napstop/features/monetization/presentation/widgets/house_ad_card.dart';

import '../../../helpers/app_harness.dart';
import '../../../helpers/fake_key_value_store.dart';
import 'monetization_harness.dart';

const Size _tall = Size(390, 3600);

Finder get _proRow => find.byKey(const ValueKey('settings-pro'));
Finder get _adsSwitch => find.text('Quảng cáo từ Google');

bool _switchValue(WidgetTester tester) => tester
    .widget<NapSwitchRow>(
      find.ancestor(of: _adsSwitch, matching: find.byType(NapSwitchRow)),
    )
    .value;

void main() {
  group('W11 screen 12', () {
    testWidgets('D1 on: Pro row (+ badge when pro) and Google ads switch', (
      tester,
    ) async {
      for (final pro in [false, true]) {
        await pumpAppHarness(
          tester,
          initialLocation: AppRoutes.settings,
          size: _tall,
          overrides: monetizationOverrides(
            gateway: FakePurchaseGateway(
              entitlement: pro
                  ? const StoreOwned(ProOwnership.purchased)
                  : const StoreNotOwned(),
            ),
          ),
        );
        expect(_proRow, findsOneWidget);
        expect(find.text('Bỏ quảng cáo và thêm tiện ích'), findsOneWidget);
        expect(find.text('Đã mua'), pro ? findsOneWidget : findsNothing);
        expect(_adsSwitch, findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('Pro row opens /pro', (tester) async {
      final h = await pumpAppHarness(
        tester,
        initialLocation: AppRoutes.settings,
        size: _tall,
        overrides: monetizationOverrides(),
      );
      await tester.tap(_proRow);
      await tester.pumpAndSettle();
      expect(h.location, AppRoutes.pro);
    });

    testWidgets('switch: unknown shows off; on → granted; off → denied', (
      tester,
    ) async {
      final kv = FakeKeyValueStore();
      await pumpAppHarness(
        tester,
        initialLocation: AppRoutes.settings,
        size: _tall,
        keyValueStore: kv,
        overrides: monetizationOverrides(),
      );
      expect(_switchValue(tester), isFalse);
      await tester.tap(_adsSwitch);
      await tester.pumpAndSettle();
      expect(kv.values['ads.consent'], 'choice=granted;version=1');
      expect(_switchValue(tester), isTrue);
      await tester.tap(_adsSwitch);
      await tester.pumpAndSettle();
      expect(kv.values['ads.consent'], 'choice=denied;version=1');
      expect(_switchValue(tester), isFalse);
    });

    testWidgets('switch write fails → snack, back to the old value', (
      tester,
    ) async {
      final kv = FakeKeyValueStore();
      await pumpAppHarness(
        tester,
        initialLocation: AppRoutes.settings,
        size: _tall,
        keyValueStore: kv,
        overrides: monetizationOverrides(),
      );
      kv.error = StateError('disk');
      await tester.tap(_adsSwitch);
      await tester.pumpAndSettle();
      expect(find.text('Chưa lưu được lựa chọn. Thử lại.'), findsOneWidget);
      expect(_switchValue(tester), isFalse);
    });

    testWidgets('D1 off: neither row', (tester) async {
      await pumpAppHarness(
        tester,
        initialLocation: AppRoutes.settings,
        size: _tall,
        overrides: monetizationOverrides(monetization: false),
      );
      expect(_proRow, findsNothing);
      expect(_adsSwitch, findsNothing);
      expect(find.text('NapStop Pro'), findsNothing);
    });
  });

  testWidgets(
    'W12 default build: no ad, no Pro row on screens 1, 11, 12',
    (tester) async {
      expect(kMonetizationUiEnabled, isFalse);
      for (final location in [
        AppRoutes.home,
        AppRoutes.history,
        AppRoutes.settings,
      ]) {
        await pumpAppHarness(tester, initialLocation: location, size: _tall);
        expect(find.byType(HouseAdCard), findsNothing, reason: location);
        expect(find.byType(AdConsentCard), findsNothing, reason: location);
        expect(find.text('Quảng cáo'), findsNothing, reason: location);
        expect(_proRow, findsNothing, reason: location);
        expect(_adsSwitch, findsNothing, reason: location);
        await tester.pumpWidget(const SizedBox());
      }
    },
    // A build with NAPSTOP_MONETIZATION=on is not the default build.
    skip: kMonetizationDefine == 'on',
  );

  test('W14 T42.1 keys in vi and en, vi with a description', () {
    Map<String, dynamic> read(String path) =>
        jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
    final vi = read('lib/l10n/app_vi.arb');
    final en = read('lib/l10n/app_en.arb');
    const keys = [
      'adLabel',
      'adReport',
      'adReportSemantic',
      'adRemove',
      'houseAdProTitle',
      'houseAdProBody',
      'adConsentTitle',
      'adConsentBody',
      'adConsentAllow',
      'adConsentDeny',
      'adConsentSaveFailed',
      'adReportSubjectWord',
      'adReportPrompt',
      'proTitle',
      'proSubtitle',
      'proBenefitNoAds',
      'proBenefitCommute',
      'proBenefitWidget',
      'proBenefitSounds',
      'proBenefitPlaces',
      'proFreeForever',
      'proFamilySharing',
      'proBuyLifetime',
      'proRestore',
      'proOwned',
      'proThanks',
      'proPending',
      'proUnavailable',
      'proPurchaseFailed',
      'proRestored',
      'proRestoreNone',
      'proPrivacy',
      'proTerms',
      'settingsPro',
      'settingsProHint',
      'settingsProOwned',
      'settingsAdsConsent',
      'settingsAdsConsentHint',
    ];
    for (final k in keys) {
      expect(vi[k], isA<String>(), reason: k);
      expect(en[k], isA<String>(), reason: k);
      final meta = vi['@$k'] as Map<String, dynamic>?;
      expect(meta?['description'], isA<String>(), reason: '@$k');
    }
    expect(vi['adLabel'], 'Quảng cáo');
    expect(vi['proBuyLifetime'], 'Mua một lần · {price}');
    final placeholders =
        (vi['@proBuyLifetime'] as Map<String, dynamic>)['placeholders']
            as Map<String, dynamic>;
    expect((placeholders['price'] as Map<String, dynamic>)['type'], 'String');
  });
}
