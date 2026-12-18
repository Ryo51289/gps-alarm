// T47 FA02, full matrix (tester): text scale 1.0/1.5/2.0 × 320x568,
// 360x640, 480x800 × vi/en × light/dark. Screen 1 with a running route and
// a 40-character label, the switch sheet (with both warnings), the warning
// sheet and the R4 banner: no overflow, every switch and sheet button on
// screen and ≥ 44 px. (Screen "Quản lý tuyến" and screen 3 in edit mode
// are T47.2.)
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/core/bridge/core_bridge.dart';
import 'package:napstop/core/design/design.dart';
import 'package:napstop/core/trip/domain/favorite_route.dart';
import 'package:napstop/core/trip/domain/trip_destination.dart';
import 'package:napstop/core/trip/trip_providers.dart';
import 'package:napstop/features/favorites/presentation/widgets/favorite_route_tile.dart';

import '../../../helpers/app_harness.dart';
import '../../../helpers/fake_core_bridge.dart';
import '../../../helpers/trip_fixtures.dart';

const TripDestination _longDest = TripDestination(
  name: 'Bến xe khách trung tâm thành phố Đà Nẵng mới (cổng phía Tây)',
  lat: 16.0544,
  lng: 108.1720,
  kind: DestinationKind.coach,
  detail: 'Đà Nẵng',
);

/// 40 UTF-16 code units (kMaxFavoriteLabelLength).
const String _longLabel = 'Về quê ngoại ở Đà Nẵng dịp Tết năm nay!!';

Finder _tile(FavoriteIcon icon) => find.byWidgetPredicate(
  (w) => w is FavoriteRouteTile && w.route.icon == icon,
);

Future<void> _seed(ProviderContainer c) async {
  await seedData(
    c,
    places: const {
      FavoriteIcon.home: kHomeAddress,
      FavoriteIcon.hometown: kHometown,
    },
    routes: const [
      FavoriteRouteInput(
        icon: FavoriteIcon.star,
        destination: _longDest,
        label: _longLabel,
      ),
    ],
  );
  // The running trip is the long route (switch on, "Đang theo dõi").
  await c
      .read(tripsRepositoryProvider)
      .insertStarted(sampleRecord(id: 'trip-1', destination: _longDest));
}

void _expectOnScreen(WidgetTester tester, Finder f, Size size) {
  final r = tester.getRect(f);
  expect(r.left, greaterThanOrEqualTo(-0.01), reason: '$f left');
  expect(r.right, lessThanOrEqualTo(size.width + 0.01), reason: '$f right');
  expect(r.top, greaterThanOrEqualTo(-0.01), reason: '$f top');
  expect(r.bottom, lessThanOrEqualTo(size.height + 0.01), reason: '$f bottom');
}

Future<void> _show(WidgetTester tester, Finder f, Size size) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  _expectOnScreen(tester, f, size);
}

/// Button [label] is reachable, on screen and ≥ 44 px tall.
Future<void> _button(WidgetTester tester, String label, Size size) async {
  final f = find.widgetWithText(NapButton, label);
  expect(f, findsOneWidget, reason: label);
  await _show(tester, f, size);
  expect(tester.getSize(f).height, greaterThanOrEqualTo(44), reason: label);
}

void main() {
  const sizes = [Size(320, 568), Size(360, 640), Size(480, 800)];
  for (final scale in const [1.0, 1.5, 2.0]) {
    for (final size in sizes) {
      for (final locale in const ['vi', 'en']) {
        for (final theme in const [NapThemeKind.light, NapThemeKind.dark]) {
          final vi = locale == 'vi';
          testWidgets('FA02 x$scale ${size.width.toInt()}x'
              '${size.height.toInt()} $locale ${theme.name}', (tester) async {
            final bridge = FakeCoreBridge(
              active: activeTrip(destinationName: _longDest.name),
              deviceStatusValue: deviceStatusMsg(
                batteryPct: 4,
                alarmMuted: true,
              ),
            );
            await pumpAppHarness(
              tester,
              bridge: bridge,
              seed: _seed,
              textScale: scale,
              locale: Locale(locale),
              size: size,
              theme: theme,
            );
            expect(tester.takeException(), isNull);

            // Rows: every switch fully on screen, rows ≥ 64 px.
            for (final icon in FavoriteIcon.values) {
              if (icon == FavoriteIcon.work) {
                continue;
              }
              final sw = find.descendant(
                of: _tile(icon),
                matching: find.byType(Switch),
              );
              await _show(tester, sw, size);
              expect(
                tester.getSize(_tile(icon)).height,
                greaterThanOrEqualTo(kFavoriteRowMinHeight),
              );
            }
            expect(
              tester
                  .widget<Switch>(
                    find.descendant(
                      of: _tile(FavoriteIcon.star),
                      matching: find.byType(Switch),
                    ),
                  )
                  .value,
              isTrue,
            );

            // Switch sheet (another trip runs) with both warnings.
            await _show(tester, _tile(FavoriteIcon.home), size);
            await tester.tap(_tile(FavoriteIcon.home));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            await _button(tester, vi ? 'Đổi tuyến' : 'Switch', size);
            await _button(
              tester,
              vi ? 'Giữ chuyến cũ' : 'Keep current trip',
              size,
            );
            await tester.tap(
              find.widgetWithText(
                NapButton,
                vi ? 'Giữ chuyến cũ' : 'Keep current trip',
              ),
            );
            await tester.pumpAndSettle();

            // Warning sheet (no trip).
            bridge
              ..active = null
              ..emit(tripEnded());
            await tester.pumpAndSettle();
            await _show(tester, _tile(FavoriteIcon.home), size);
            await tester.tap(_tile(FavoriteIcon.home));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            await _button(tester, vi ? 'Vẫn bắt đầu' : 'Start anyway', size);
            await _button(tester, vi ? 'Huỷ' : 'Cancel', size);
            await tester.tap(
              find.widgetWithText(NapButton, vi ? 'Huỷ' : 'Cancel'),
            );
            await tester.pumpAndSettle();
            expect(bridge.callCount('startTrip'), 0);

            // R4 banner: switch fails after the stop.
            bridge
              ..active = activeTrip(destinationName: _longDest.name)
              ..deviceStatusValue = deviceStatusMsg()
              ..startTripError = const BridgeException(
                BridgeErrorCode.startFailed,
                rawCode: 'start-failed',
              )
              ..emit(TripStateUpdateMsg(state: tripState()));
            await tester.pumpAndSettle();
            await _show(tester, _tile(FavoriteIcon.home), size);
            await tester.tap(_tile(FavoriteIcon.home));
            await tester.pumpAndSettle();
            final confirm = find.widgetWithText(
              NapButton,
              vi ? 'Đổi tuyến' : 'Switch',
            );
            await _show(tester, confirm, size);
            await tester.tap(confirm);
            await tester.pump();
            await tester.pump();
            bridge
              ..active = null
              ..emit(tripEnded());
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            final banner = find.byType(NapBanner);
            expect(banner, findsOneWidget);
            await _show(tester, banner, size);
            await _button(tester, vi ? 'Thử lại' : 'Retry', size);
          });
        }
      }
    }
  }
}
