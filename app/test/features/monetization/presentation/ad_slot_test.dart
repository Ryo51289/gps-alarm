// T42.1 W01-W08, W13: the ad slot on screens 1 and 11.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/app/router/app_routes.dart';
import 'package:napstop/core/design/design.dart';
import 'package:napstop/core/storage/key_value_store.dart';
import 'package:napstop/core/telemetry/remote_config/engine_params_providers.dart';
import 'package:napstop/core/trip/domain/trip_record.dart';
import 'package:napstop/features/feedback/data/feedback_launcher.dart';
import 'package:napstop/features/history/presentation/history_providers.dart';
import 'package:napstop/features/history/presentation/widgets/history_trip_tile.dart';
import 'package:napstop/features/home/presentation/widgets/active_trip_card.dart';
import 'package:napstop/features/home/presentation/widgets/readiness_card.dart';
import 'package:napstop/features/monetization/data/ad_network_port.dart';
import 'package:napstop/features/monetization/data/fake_purchase_gateway.dart';
import 'package:napstop/features/monetization/domain/entitlement.dart';
import 'package:napstop/features/monetization/presentation/widgets/ad_consent_card.dart';
import 'package:napstop/features/monetization/presentation/widgets/ad_slot.dart';
import 'package:napstop/features/monetization/presentation/widgets/house_ad_card.dart';
import 'package:napstop/features/settings/presentation/settings_providers.dart';

import '../../../helpers/app_harness.dart';
import '../../../helpers/fake_key_value_store.dart';
import '../../../helpers/trip_fixtures.dart';
import '../../alarm_settings/helpers/alarm_settings_fakes.dart';
import 'monetization_harness.dart';

const Size _tall = Size(390, 2400);

Future<AppHarness> _pump(
  WidgetTester tester, {
  String location = AppRoutes.home,
  List<Override> overrides = const [],
  KeyValueStore? kv,
  Future<void> Function(ProviderContainer)? seed,
  double textScale = 1,
  NapThemeKind theme = NapThemeKind.light,
  Size size = _tall,
}) => pumpAppHarness(
  tester,
  initialLocation: location,
  size: size,
  textScale: textScale,
  theme: theme,
  keyValueStore: kv,
  seed: seed,
  overrides: overrides,
);

Finder get _house => find.byType(HouseAdCard);
Finder get _consent => find.byType(AdConsentCard);
Finder get _fakeBanner => find.byKey(const ValueKey('fake-ad-network-banner'));

/// Content height of the slot's scroll view.
double _extent(WidgetTester tester) => tester
    .state<ScrollableState>(find.byType(Scrollable).first)
    .position
    .maxScrollExtent;

void main() {
  testWidgets('W01 home: house banner is the last child, after readiness', (
    tester,
  ) async {
    final h = await _pump(tester, overrides: monetizationOverrides());
    expect(_house, findsOneWidget);
    expect(
      tester.getTopLeft(_house).dy,
      greaterThan(tester.getBottomLeft(find.byType(ReadinessCard)).dy),
    );
    final column = tester.widget<Column>(
      find
          .ancestor(of: find.byType(AdSlot), matching: find.byType(Column))
          .first,
    );
    expect(column.children.last, isA<AdSlot>());
    expect(find.text('Quảng cáo'), findsOneWidget);
    final report = find.ancestor(
      of: find.text('Báo cáo'),
      matching: find.byType(NapButton),
    );
    final size = tester.getSize(report);
    expect(size.width, greaterThanOrEqualTo(44));
    expect(size.height, greaterThanOrEqualTo(44));
    final semantics = tester.ensureSemantics();
    await tester.pump();
    expect(find.bySemanticsLabel('Báo cáo quảng cáo này'), findsOneWidget);
    semantics.dispose();

    await tester.ensureVisible(find.text('Bỏ quảng cáo'));
    await tester.tap(find.text('Bỏ quảng cáo'));
    await tester.pumpAndSettle();
    expect(h.location, AppRoutes.pro);
  });

  testWidgets('W02 a trip starts → the slot empties at the next frame', (
    tester,
  ) async {
    for (final location in [AppRoutes.home, AppRoutes.history]) {
      final trips = TripFeed();
      await _pump(
        tester,
        location: location,
        overrides: monetizationOverrides(trips: trips),
      );
      expect(_house, findsOneWidget, reason: location);
      trips.emit(kRunningTrip);
      // Let the event reach the provider (no frame), then ONE frame.
      await tester.idle();
      await tester.pump();
      expect(_house, findsNothing, reason: location);
      trips.emit(null);
      await tester.pumpAndSettle();
      expect(_house, findsOneWidget, reason: '$location trip over');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('W02 home: never a frame with both the trip card and an ad', (
    tester,
  ) async {
    final trips = TripFeed();
    await _pump(tester, overrides: monetizationOverrides(trips: trips));
    expect(_house, findsOneWidget);
    trips.emit(kRunningTrip);
    for (var i = 0; i < 4; i++) {
      await tester.pump();
      expect(
        find.byType(ActiveTripCard).evaluate().isNotEmpty &&
            _house.evaluate().isNotEmpty,
        isFalse,
        reason: 'frame $i',
      );
    }
    expect(find.byType(ActiveTripCard), findsOneWidget);
    expect(_house, findsNothing);
  });

  testWidgets('W03 Pro: no slot content and no extra space (screens 1, 11)', (
    tester,
  ) async {
    for (final location in [AppRoutes.home, AppRoutes.history]) {
      await _pump(
        tester,
        location: location,
        size: const Size(390, 600),
        overrides: monetizationOverrides(monetization: false),
      );
      final base = _extent(tester);
      await tester.pumpWidget(const SizedBox());

      await _pump(
        tester,
        location: location,
        size: const Size(390, 600),
        overrides: monetizationOverrides(
          gateway: FakePurchaseGateway(
            entitlement: const StoreOwned(ProOwnership.purchased),
          ),
        ),
      );
      expect(find.byType(AdSlot), findsOneWidget, reason: location);
      expect(_house, findsNothing);
      expect(find.text('Quảng cáo'), findsNothing);
      expect(_extent(tester), base, reason: location);
      await tester.pumpWidget(const SizedBox());
    }
  });

  group('W04 history', () {
    Future<void> seed5(ProviderContainer c) => seedData(
      c,
      trips: [
        for (var i = 0; i < 5; i++)
          sampleRecord(id: 't$i', startedAtMs: 1700000000000 + i * 1000),
      ],
    );

    testWidgets('after the 5th trip', (tester) async {
      await _pump(
        tester,
        location: AppRoutes.history,
        seed: seed5,
        overrides: monetizationOverrides(),
      );
      expect(_house, findsOneWidget);
      final tiles = find.byType(HistoryTripTile);
      expect(tiles, findsNWidgets(5));
      final lastTileBottom = tiles
          .evaluate()
          .map((e) => tester.getBottomLeft(find.byWidget(e.widget)).dy)
          .reduce((a, b) => a > b ? a : b);
      expect(tester.getTopLeft(_house).dy, greaterThan(lastTileBottom));
    });

    testWidgets('after the empty message', (tester) async {
      await _pump(
        tester,
        location: AppRoutes.history,
        overrides: monetizationOverrides(),
      );
      expect(_house, findsOneWidget);
      expect(
        tester.getTopLeft(_house).dy,
        greaterThan(tester.getBottomLeft(find.textContaining('Chưa có')).dy),
      );
    });

    testWidgets('not while loading, not after an error', (tester) async {
      for (final fail in [false, true]) {
        await _pump(
          tester,
          location: AppRoutes.history,
          overrides: [
            ...monetizationOverrides(),
            historyProvider.overrideWith(
              (ref) => fail
                  ? Stream<List<TripRecord>>.error(StateError('db'))
                  : const Stream<List<TripRecord>>.empty(),
            ),
          ],
        );
        expect(find.byType(AdSlot), findsNothing, reason: 'fail=$fail');
        await tester.pumpWidget(const SizedBox());
      }
    });
  });

  group('consent card (fake network)', () {
    testWidgets('W05 allow → network box; deny → house', (tester) async {
      for (final (button, stored, expected) in [
        ('Đồng ý', 'choice=granted;version=1', _fakeBanner),
        ('Không, cảm ơn', 'choice=denied;version=1', _house),
      ]) {
        final kv = FakeKeyValueStore();
        await _pump(
          tester,
          kv: kv,
          overrides: monetizationOverrides(
            config: kNetworkOn,
            network: FakeAdNetwork(),
          ),
        );
        expect(_consent, findsOneWidget);
        expect(find.text('Báo cáo'), findsNothing);
        expect(find.text('Quảng cáo'), findsOneWidget);
        await tester.ensureVisible(find.text(button));
        await tester.tap(find.text(button));
        await tester.pumpAndSettle();
        expect(kv.values['ads.consent'], stored);
        expect(_consent, findsNothing);
        expect(expected, findsOneWidget, reason: button);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('consent answers have the same size and style', (tester) async {
      await _pump(
        tester,
        overrides: monetizationOverrides(
          config: kNetworkOn,
          network: FakeAdNetwork(),
        ),
      );
      NapButton button(String text) => tester.widget<NapButton>(
        find.ancestor(of: find.text(text), matching: find.byType(NapButton)),
      );
      final allow = button('Đồng ý');
      final deny = button('Không, cảm ơn');
      expect(allow.variant, deny.variant);
      expect(allow.size, deny.size);
      Finder box(String t) =>
          find.ancestor(of: find.text(t), matching: find.byType(NapButton));
      expect(
        tester.getSize(box('Đồng ý')),
        tester.getSize(box('Không, cảm ơn')),
      );
    });

    testWidgets('W06 write fails → snack, card stays', (tester) async {
      final kv = FakeKeyValueStore();
      await _pump(
        tester,
        kv: kv,
        overrides: monetizationOverrides(
          config: kNetworkOn,
          network: FakeAdNetwork(),
        ),
      );
      kv.error = StateError('disk');
      await tester.ensureVisible(find.text('Đồng ý'));
      await tester.tap(find.text('Đồng ý'));
      await tester.pumpAndSettle();
      expect(find.text('Chưa lưu được lựa chọn. Thử lại.'), findsOneWidget);
      expect(_consent, findsOneWidget);
    });

    testWidgets('W07 SDK failed + granted → house banner', (tester) async {
      await _pump(
        tester,
        kv: FakeKeyValueStore({'ads.consent': 'choice=granted;version=1'}),
        overrides: monetizationOverrides(
          config: kNetworkOn,
          network: FakeAdNetwork(failed: true),
        ),
      );
      expect(_house, findsOneWidget);
      expect(_fakeBanner, findsNothing);
    });

    testWidgets('SDK fails during the session → house banner', (tester) async {
      final network = FakeAdNetwork();
      await _pump(
        tester,
        kv: FakeKeyValueStore({'ads.consent': 'choice=granted;version=1'}),
        overrides: monetizationOverrides(config: kNetworkOn, network: network),
      );
      expect(_fakeBanner, findsOneWidget);
      network.fail();
      await tester.pumpAndSettle();
      expect(_house, findsOneWidget);
    });
  });

  group('W08 report', () {
    List<Override> reportOverrides(
      List<Uri> uris, {
      required bool answer,
      Completer<void>? gate,
    }) => [
      ...monetizationOverrides(),
      appVersionProvider.overrideWith(
        (ref) => Future.value((version: '0.1.0', build: '1')),
      ),
      engineParamsReaderProvider.overrideWithValue(FakeEngineParamsReader()),
      feedbackLauncherProvider.overrideWithValue((uri) async {
        uris.add(uri);
        await gate?.future;
        return answer;
      }),
    ];

    Finder reportButton() => find.text('Báo cáo');

    testWidgets('mail app → mailto with the ad line; one call per tap', (
      tester,
    ) async {
      final uris = <Uri>[];
      final gate = Completer<void>();
      await _pump(
        tester,
        overrides: reportOverrides(uris, answer: true, gate: gate),
      );
      await tester.ensureVisible(reportButton());
      await tester.tap(reportButton());
      await tester.pump();
      await tester.tap(reportButton(), warnIfMissed: false);
      await tester.pump();
      gate.complete();
      await tester.pumpAndSettle();
      expect(uris, hasLength(1));
      final s = uris.single.toString();
      expect(
        s,
        startsWith(
          'mailto:giftff02@gmail.com?subject='
          '%5BNapStop%5D%20B%C3%A1o%20c%C3%A1o',
        ),
      );
      expect(s, contains('Ad%3A%20home%2C%20house'));
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('no mail app → T28.4 fallback dialog', (tester) async {
      final uris = <Uri>[];
      await _pump(tester, overrides: reportOverrides(uris, answer: false));
      await tester.ensureVisible(reportButton());
      await tester.tap(reportButton());
      await tester.pumpAndSettle();
      expect(uris, hasLength(1));
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('giftff02@gmail.com'), findsOneWidget);
    });
  });

  group('W13 large text, both themes', () {
    for (final theme in NapThemeKind.values) {
      testWidgets('${theme.name}: no overflow, label contrast ≥ 4.5', (
        tester,
      ) async {
        for (final consent in [false, true]) {
          await _pump(
            tester,
            theme: theme,
            textScale: 2,
            overrides: monetizationOverrides(
              config: consent ? kNetworkOn : kHouseOn,
              network: consent ? FakeAdNetwork() : null,
            ),
          );
          expect(tester.takeException(), isNull);
          expect(consent ? _consent : _house, findsOneWidget);
          await tester.ensureVisible(find.text('Bỏ quảng cáo'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final label = tester.widget<Text>(find.text('Quảng cáo'));
          final colors = NapThemes.colorsOf(theme);
          final background = Theme.of(tester.element(find.text('Quảng cáo')))
              .scaffoldBackgroundColor;
          expect(
            contrastRatio(label.style!.color!, background),
            greaterThanOrEqualTo(4.5),
          );
          expect(label.style!.color, colors.textSecondary);
          for (final text in [
            if (consent) ...['Đồng ý', 'Không, cảm ơn'],
            'Bỏ quảng cáo',
          ]) {
            final b = find.ancestor(
              of: find.text(text),
              matching: find.byType(NapButton),
            );
            expect(tester.getSize(b).height, greaterThanOrEqualTo(44));
          }
          await tester.pumpWidget(const SizedBox());
        }
      });
    }
  });
}
