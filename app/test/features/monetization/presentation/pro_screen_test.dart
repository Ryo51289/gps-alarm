// T42.1 W09, W10: the NapStop Pro screen with the fake store.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/app/router/app_routes.dart';
import 'package:napstop/core/design/design.dart';
import 'package:napstop/features/destination/presentation/widgets/osm_attribution.dart';
import 'package:napstop/features/monetization/data/fake_purchase_gateway.dart';
import 'package:napstop/features/monetization/domain/ad_decision.dart';
import 'package:napstop/features/monetization/domain/entitlement.dart';
import 'package:napstop/features/monetization/domain/purchase_gateway.dart';
import 'package:napstop/features/monetization/presentation/monetization_providers.dart';
import 'package:napstop/features/monetization/presentation/pro_screen.dart';

import '../../../helpers/app_harness.dart';
import 'monetization_harness.dart';

const String _buyLabel = 'Mua một lần · 79.000 ₫';

Future<AppHarness> _pump(
  WidgetTester tester,
  FakePurchaseGateway gateway, {
  List<Override> extra = const [],
  bool settle = true,
}) => pumpAppHarness(
  tester,
  initialLocation: AppRoutes.pro,
  size: const Size(390, 1200),
  settle: settle,
  overrides: [
    ...monetizationOverrides(gateway: gateway),
    ...extra,
  ],
);

NapButton _button(WidgetTester tester, String key) => tester.widget<NapButton>(
  find.descendant(
    of: find.byKey(ValueKey(key)),
    matching: find.byType(NapButton),
  ),
);

bool _enabled(WidgetTester tester, String key) =>
    _button(tester, key).onPressed != null;

Future<void> _tapKey(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
}

void main() {
  group('W09 states', () {
    testWidgets('slow load → loading, then ready with the store price', (
      tester,
    ) async {
      final g = FakePurchaseGateway(delay: const Duration(seconds: 1));
      await _pump(tester, g, settle: false);
      await tester.pump();
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsWidgets);
      expect(_enabled(tester, 'pro-buy'), isFalse);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text(_buyLabel), findsOneWidget);
      expect(_enabled(tester, 'pro-buy'), isTrue);
      expect(_enabled(tester, 'pro-restore'), isTrue);
    });

    testWidgets('no product → unavailable + retry; restore still on', (
      tester,
    ) async {
      final g = FakePurchaseGateway(productAvailable: false);
      await _pump(tester, g);
      expect(find.text('Chưa kết nối được cửa hàng. Thử lại sau.'), findsOne);
      expect(_enabled(tester, 'pro-buy'), isFalse);
      expect(_enabled(tester, 'pro-restore'), isTrue);
      g.productAvailable = true;
      await tester.tap(find.text('Thử lại'));
      await tester.pumpAndSettle();
      expect(find.text(_buyLabel), findsOneWidget);
      expect(_enabled(tester, 'pro-buy'), isTrue);
    });

    testWidgets('buy success → owned + thanks', (tester) async {
      final g = FakePurchaseGateway();
      final h = await _pump(tester, g);
      await _tapKey(tester, 'pro-buy');
      expect(find.text('Cảm ơn bạn đã ủng hộ NapStop!'), findsOneWidget);
      expect(find.text('Bạn đang dùng NapStop Pro'), findsOneWidget);
      expect(find.byKey(const ValueKey('pro-buy')), findsNothing);
      expect(find.text('Chính sách quyền riêng tư'), findsOneWidget);
      expect(h.read(entitlementProvider).status, ProStatus.pro);
    });

    testWidgets('buy cancelled → ready, no snack', (tester) async {
      final g = FakePurchaseGateway(buyResult: PurchaseOutcome.cancelled);
      await _pump(tester, g);
      await _tapKey(tester, 'pro-buy');
      expect(find.byType(SnackBar), findsNothing);
      expect(_enabled(tester, 'pro-buy'), isTrue);
    });

    testWidgets('buy pending → pending, buy off', (tester) async {
      final g = FakePurchaseGateway(buyResult: PurchaseOutcome.pending);
      await _pump(tester, g);
      await _tapKey(tester, 'pro-buy');
      expect(find.text('Đang chờ thanh toán'), findsOneWidget);
      expect(_enabled(tester, 'pro-buy'), isFalse);
    });

    testWidgets('buy failed → ready + snack', (tester) async {
      final g = FakePurchaseGateway(buyResult: PurchaseOutcome.failed);
      await _pump(tester, g);
      await _tapKey(tester, 'pro-buy');
      expect(find.text('Chưa mua được. Thử lại sau.'), findsOneWidget);
      expect(_enabled(tester, 'pro-buy'), isTrue);
    });

    testWidgets('already owned → owned', (tester) async {
      final g = FakePurchaseGateway(buyResult: PurchaseOutcome.alreadyOwned);
      await _pump(tester, g);
      await _tapKey(tester, 'pro-buy');
      expect(find.text('Bạn đang dùng NapStop Pro'), findsOneWidget);
    });

    testWidgets('busy: both buttons off while buying', (tester) async {
      final g = FakePurchaseGateway();
      await _pump(tester, g);
      g.delay = const Duration(seconds: 1);
      await tester.tap(find.byKey(const ValueKey('pro-buy')));
      await tester.pump();
      expect(_enabled(tester, 'pro-buy'), isFalse);
      expect(_enabled(tester, 'pro-restore'), isFalse);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('pro-buy')),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Bạn đang dùng NapStop Pro'), findsOneWidget);
    });

    testWidgets('restore: restored / nothing / failed', (tester) async {
      for (final (result, snack, owned) in [
        (
          RestoreOutcome.nothingFound,
          'Không tìm thấy giao dịch nào để khôi '
              'phục.',
          false,
        ),
        (
          RestoreOutcome.failed,
          'Chưa kết nối được cửa hàng. Thử lại sau.',
          false,
        ),
        (RestoreOutcome.restored, 'Đã khôi phục NapStop Pro.', true),
      ]) {
        final g = FakePurchaseGateway(restoreResult: result);
        await _pump(tester, g);
        await _tapKey(tester, 'pro-restore');
        expect(find.text(snack), findsOneWidget, reason: '$result');
        expect(
          find.text('Bạn đang dùng NapStop Pro'),
          owned ? findsOneWidget : findsNothing,
        );
        expect(g.restoreCalls, 1);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('restore is never called on open', (tester) async {
      final g = FakePurchaseGateway();
      await _pump(tester, g);
      expect(g.restoreCalls, 0);
    });
  });

  group('W10 content', () {
    testWidgets('Android: benefits = shipped only, links, no Family line', (
      tester,
    ) async {
      final uris = <Uri>[];
      await _pump(
        tester,
        FakePurchaseGateway(),
        extra: [
          externalUrlLauncherProvider.overrideWithValue((uri) async {
            uris.add(uri);
            return true;
          }),
        ],
      );
      expect(
        find.text('Báo thức và mọi cảnh báo an toàn luôn miễn phí.'),
        findsOneWidget,
      );
      expect(find.text('Khôi phục giao dịch'), findsOneWidget);
      expect(find.text('Không quảng cáo'), findsOneWidget);
      for (final hidden in [
        'Tuyến đi làm: tự bật theo dõi',
        'Widget 1 chạm',
        'Âm báo của riêng bạn',
        'Lưu không giới hạn địa điểm',
      ]) {
        expect(find.text(hidden), findsNothing);
      }
      expect(
        find.text('Dùng chung được với gia đình qua Chia sẻ trong gia đình.'),
        findsNothing,
      );
      await tester.tap(find.text('Chính sách quyền riêng tư'));
      await tester.tap(find.text('Điều khoản sử dụng'));
      await tester.pumpAndSettle();
      expect(uris, [kProPrivacyUri, kProPrivacyUri]);
    });

    testWidgets('iOS + family shareable → Family line; terms = Apple EULA', (
      tester,
    ) async {
      final uris = <Uri>[];
      await _pump(
        tester,
        FakePurchaseGateway(),
        extra: [
          externalUrlLauncherProvider.overrideWithValue((uri) async {
            uris.add(uri);
            return true;
          }),
        ],
      );
      expect(
        find.text('Dùng chung được với gia đình qua Chia sẻ trong gia đình.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Điều khoản sử dụng'));
      await tester.pumpAndSettle();
      expect(uris, [kAppleStandardEulaUri]);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('iOS, not family shareable → no Family line', (tester) async {
      await _pump(tester, FakePurchaseGateway(familyShareable: false));
      expect(
        find.text('Dùng chung được với gia đình qua Chia sẻ trong gia đình.'),
        findsNothing,
      );
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('owned on open → owned view', (tester) async {
      await _pump(
        tester,
        FakePurchaseGateway(
          entitlement: const StoreOwned(ProOwnership.familyShared),
        ),
      );
      expect(find.text('Bạn đang dùng NapStop Pro'), findsOneWidget);
      expect(find.byKey(const ValueKey('pro-buy')), findsNothing);
    });
  });

  test('phase function', () {
    expect(
      proScreenPhaseOf(
        status: ProStatus.pro,
        pending: true,
        product: const AsyncLoading(),
      ),
      ProScreenPhase.owned,
    );
    expect(
      proScreenPhaseOf(
        status: ProStatus.free,
        pending: false,
        product: const AsyncData(null),
      ),
      ProScreenPhase.unavailable,
    );
    expect(proTermsUriFor(TargetPlatform.android), kProPrivacyUri);
    expect(proTermsUriFor(TargetPlatform.iOS), kAppleStandardEulaUri);
  });
}
