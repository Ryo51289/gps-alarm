// T47 FA01, FA02: accessibility of the route switches and their sheets.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/core/design/design.dart';
import 'package:napstop/core/trip/domain/favorite_route.dart';
import 'package:napstop/features/favorites/presentation/widgets/favorite_route_tile.dart';

import '../../../helpers/app_harness.dart';
import '../../../helpers/fake_core_bridge.dart';
import '../../../helpers/trip_fixtures.dart';

Finder _tile(FavoriteIcon icon) => find.byWidgetPredicate(
  (w) => w is FavoriteRouteTile && w.route.icon == icon,
);

void main() {
  for (final theme in [NapThemeKind.light, NapThemeKind.dark]) {
    testWidgets('FA01 ${theme.name}: tap targets and contrast', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpAppHarness(tester, seed: seedW01, theme: theme);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      for (final icon in [FavoriteIcon.home, FavoriteIcon.hometown]) {
        expect(
          tester.getSize(_tile(icon)).height,
          greaterThanOrEqualTo(kFavoriteRowMinHeight),
        );
      }
      handle.dispose();
    });
  }

  for (final (locale, size) in [
    ('vi', const Size(320, 568)),
    ('en', const Size(320, 568)),
    ('vi', const Size(360, 640)),
    ('vi', const Size(480, 800)),
  ]) {
    testWidgets('FA02 $locale ${size.width.toInt()}x${size.height.toInt()} '
        'text 2.0: rows, switch sheet, warning sheet', (tester) async {
      final bridge = FakeCoreBridge(
        active: activeTrip(destinationName: kLongStation),
        deviceStatusValue: deviceStatusMsg(batteryPct: 5, alarmMuted: true),
      );
      await pumpAppHarness(
        tester,
        bridge: bridge,
        seed: seedW01,
        textScale: 2,
        locale: Locale(locale),
        size: size,
      );
      expect(tester.takeException(), isNull);
      for (final icon in [FavoriteIcon.home, FavoriteIcon.hometown]) {
        await tester.ensureVisible(_tile(icon));
        await tester.pumpAndSettle();
        final sw = find.descendant(
          of: _tile(icon),
          matching: find.byType(Switch),
        );
        expect(tester.getRect(sw).right, lessThanOrEqualTo(size.width));
        expect(tester.getRect(sw).left, greaterThanOrEqualTo(0));
      }
      // Switch sheet (another trip runs), with the warnings.
      await tester.ensureVisible(_tile(FavoriteIcon.home));
      await tester.pumpAndSettle();
      await tester.tap(_tile(FavoriteIcon.home));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.text(locale == 'vi' ? 'Giữ chuyến cũ' : 'Keep current trip'),
        findsOneWidget,
      );
      // The sheet scrolls at text scale 2.0: every button is reachable.
      final keep = find.text(
        locale == 'vi' ? 'Giữ chuyến cũ' : 'Keep current trip',
      );
      await tester.ensureVisible(keep);
      await tester.pumpAndSettle();
      await tester.tap(keep);
      await tester.pumpAndSettle();

      // Warning sheet (no trip runs).
      bridge
        ..active = null
        ..emit(tripEnded());
      await tester.pumpAndSettle();
      await tester.ensureVisible(_tile(FavoriteIcon.home));
      await tester.pumpAndSettle();
      await tester.tap(_tile(FavoriteIcon.home));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.text(locale == 'vi' ? 'Vẫn bắt đầu' : 'Start anyway'),
        findsOneWidget,
      );
      expect(bridge.callCount('startTrip'), 0);
    });
  }
}

/// A long destination name for the switch sheet body.
const String kLongStation = 'Bến xe khách trung tâm thành phố Đà Nẵng mới';
