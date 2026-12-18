// T47 FW02-FW10, FW13: the route switch on screen 1, real router and fake
// bridge.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/app/router/app_routes.dart';
import 'package:napstop/core/bridge/core_bridge.dart';
import 'package:napstop/core/design/design.dart';
import 'package:napstop/core/trip/domain/favorite_route.dart';
import 'package:napstop/core/trip/domain/trip_destination.dart';
import 'package:napstop/core/trip/trip_providers.dart';
import 'package:napstop/features/favorites/presentation/widgets/favorite_route_tile.dart';

import '../../../helpers/app_harness.dart';
import '../../../helpers/fake_core_bridge.dart';
import '../../../helpers/trip_fixtures.dart';

Finder _tile(FavoriteIcon icon) => find.byWidgetPredicate(
  (w) => w is FavoriteRouteTile && w.route.icon == icon,
);

Finder _switchOf(FavoriteIcon icon) =>
    find.descendant(of: _tile(icon), matching: find.byType(Switch));

bool _isOn(WidgetTester tester, FavoriteIcon icon) =>
    tester.widget<Switch>(_switchOf(icon)).value;

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// seedW01 (home = kHomeAddress, hometown = kHometown) plus a running trip
/// row for [running] when given.
Future<void> Function(ProviderContainer) _seed({TripDestination? running}) =>
    (c) async {
      await seedW01(c);
      if (running != null) {
        await c
            .read(tripsRepositoryProvider)
            .insertStarted(sampleRecord(id: 'trip-1', destination: running));
      }
    };

void main() {
  testWidgets('FW02 tap: one startTrip, switch on, screen 4', (tester) async {
    final h = await pumpAppHarness(tester, seed: seedW01);
    expect(_isOn(tester, FavoriteIcon.home), isFalse);
    await _tap(tester, _tile(FavoriteIcon.home));
    expect(h.bridge.callCount('startTrip'), 1);
    expect(h.location, AppRoutes.tracking);
    h.router.go(AppRoutes.home);
    await tester.pumpAndSettle();
    expect(_isOn(tester, FavoriteIcon.home), isTrue);
    expect(_isOn(tester, FavoriteIcon.hometown), isFalse);
    expect(
      find.descendant(
        of: _tile(FavoriteIcon.home),
        matching: find.textContaining('Đang theo dõi'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('FW02b starting: switch shows "Đang bật…", others locked', (
    tester,
  ) async {
    final bridge = FakeCoreBridge()..startTripGate = Completer<void>();
    final h = await pumpAppHarness(tester, bridge: bridge, seed: seedW01);
    await tester.tap(_tile(FavoriteIcon.home));
    await tester.pump();
    await tester.pump();
    expect(find.text('Đang bật…'), findsOneWidget);
    expect(
      tester.widget<Switch>(_switchOf(FavoriteIcon.hometown)).onChanged,
      isNull,
    );
    // A second tap during the start does nothing (D6).
    await tester.tap(_tile(FavoriteIcon.hometown), warnIfMissed: false);
    await tester.pump();
    bridge
      ..active = activeTrip(destinationName: kHomeAddress.name)
      ..startTripGate!.complete();
    await tester.pumpAndSettle();
    expect(h.bridge.callCount('startTrip'), 1);
    expect(h.location, AppRoutes.tracking);
  });

  testWidgets('FW03 on → off: confirm, stopTrip, stays on screen 1', (
    tester,
  ) async {
    final h = await pumpAppHarness(
      tester,
      bridge: FakeCoreBridge(
        active: activeTrip(destinationName: kHomeAddress.name),
      ),
      seed: _seed(running: kHomeAddress),
    );
    expect(_isOn(tester, FavoriteIcon.home), isTrue);
    await _tap(tester, _tile(FavoriteIcon.home));
    expect(find.text('Dừng theo dõi chuyến này?'), findsOneWidget);
    // Cancel: nothing happens.
    await _tap(tester, find.text('Tiếp tục theo dõi'));
    expect(h.bridge.callCount('stopTrip'), 0);
    expect(_isOn(tester, FavoriteIcon.home), isTrue);

    await _tap(tester, _tile(FavoriteIcon.home));
    h.bridge.active = null;
    await _tap(tester, find.widgetWithText(NapButton, 'Dừng theo dõi'));
    expect(h.bridge.stopTripCalls, ['trip-1']);
    h.bridge.emit(tripEnded());
    await tester.pumpAndSettle();
    expect(h.location, AppRoutes.home);
    expect(_isOn(tester, FavoriteIcon.home), isFalse);
  });

  testWidgets('FW03b stopTrip fails: snack bar, switch stays on', (
    tester,
  ) async {
    final h = await pumpAppHarness(
      tester,
      bridge: FakeCoreBridge(
        active: activeTrip(destinationName: kHomeAddress.name),
      )..stopTripError = channelError(),
      seed: _seed(running: kHomeAddress),
    );
    await _tap(tester, _tile(FavoriteIcon.home));
    await _tap(tester, find.widgetWithText(NapButton, 'Dừng theo dõi'));
    expect(find.text('Chưa dừng được. Thử lại.'), findsOneWidget);
    expect(_isOn(tester, FavoriteIcon.home), isTrue);
    expect(h.location, AppRoutes.home);
  });

  testWidgets('FW04 switch A → B: sheet, stop then start', (tester) async {
    final h = await pumpAppHarness(
      tester,
      bridge: FakeCoreBridge(
        active: activeTrip(destinationName: kHomeAddress.name),
      ),
      seed: _seed(running: kHomeAddress),
    );
    await _tap(tester, _tile(FavoriteIcon.hometown));
    expect(find.text('Đổi sang tuyến Quê?'), findsOneWidget);
    expect(
      find.text(
        'Chuyến tới ${kHomeAddress.name} sẽ dừng. NapStop sẽ theo dõi tới '
        '${kHometown.name}.',
      ),
      findsOneWidget,
    );
    // "Giữ chuyến cũ": nothing.
    await _tap(tester, find.text('Giữ chuyến cũ'));
    expect(h.bridge.callCount('stopTrip'), 0);
    expect(h.bridge.callCount('startTrip'), 0);

    await _tap(tester, _tile(FavoriteIcon.hometown));
    await tester.tap(find.text('Đổi tuyến'));
    await tester.pump();
    await tester.pump();
    // Native drops the old trip after the stop.
    expect(h.bridge.stopTripCalls, ['trip-1']);
    h.bridge.active = null;
    await tester.pumpAndSettle();
    expect(h.bridge.stopTripCalls, ['trip-1']);
    final i = h.bridge.calls.indexOf('stopTrip');
    final j = h.bridge.calls.lastIndexOf('startTrip');
    expect(i, lessThan(j));
    expect(
      h.bridge.startTripCalls.single.config.destinationName,
      kHometown.name,
    );
    expect(h.location, AppRoutes.tracking);
  });

  testWidgets('FW05 warnings: low battery sheet, "Huỷ" starts nothing', (
    tester,
  ) async {
    final h = await pumpAppHarness(
      tester,
      bridge: FakeCoreBridge(deviceStatusValue: deviceStatusMsg(batteryPct: 5)),
      seed: seedW01,
    );
    await _tap(tester, _tile(FavoriteIcon.home));
    expect(find.text('Kiểm tra trước khi ngủ'), findsOneWidget);
    await _tap(tester, find.text('Huỷ'));
    expect(h.bridge.callCount('startTrip'), 0);
    expect(_isOn(tester, FavoriteIcon.home), isFalse);

    await _tap(tester, _tile(FavoriteIcon.home));
    await _tap(tester, find.text('Vẫn bắt đầu'));
    expect(h.bridge.callCount('startTrip'), 1);
    expect(h.location, AppRoutes.tracking);
  });

  testWidgets('FW06 blocked: sheet, "Cấp quyền" opens screen 0, no start', (
    tester,
  ) async {
    final h = await pumpAppHarness(
      tester,
      bridge: FakeCoreBridge(
        permissions: androidPermissions(precise: PermissionStateMsg.denied),
      ),
      seed: seedW01,
    );
    await _tap(tester, _tile(FavoriteIcon.home));
    expect(find.text('Chưa thể bắt đầu theo dõi'), findsOneWidget);
    expect(find.text('Bật vị trí chính xác'), findsOneWidget);
    await _tap(tester, find.text('Cấp quyền'));
    expect(h.location, AppRoutes.onboarding);
    expect(h.bridge.callCount('startTrip'), 0);
  });

  testWidgets('FW07 ringing: tap opens screen 4, no stop', (tester) async {
    final h = await pumpAppHarness(
      tester,
      bridge: FakeCoreBridge(
        active: activeTrip(
          destinationName: kHomeAddress.name,
          phase: TripPhaseMsg.alarming,
        ),
      ),
      seed: _seed(running: kHomeAddress),
    );
    await _tap(tester, _tile(FavoriteIcon.home));
    expect(h.location, AppRoutes.tracking);
    expect(h.bridge.callCount('stopTrip'), 0);
  });

  testWidgets('FW09 after a restart the switch follows native', (tester) async {
    await pumpAppHarness(
      tester,
      bridge: FakeCoreBridge(
        active: activeTrip(destinationName: kHometown.name),
      ),
      seed: _seed(running: kHometown),
    );
    expect(_isOn(tester, FavoriteIcon.hometown), isTrue);
    expect(_isOn(tester, FavoriteIcon.home), isFalse);
  });

  testWidgets('FW09b history row without a native trip: all off', (
    tester,
  ) async {
    await pumpAppHarness(tester, seed: _seed(running: kHometown));
    expect(_isOn(tester, FavoriteIcon.hometown), isFalse);
    expect(_isOn(tester, FavoriteIcon.home), isFalse);
  });

  testWidgets('FW09c state unknown: switches locked until currentTrip', (
    tester,
  ) async {
    final bridge = FakeCoreBridge()..currentTripGate = Completer<void>();
    final h = await pumpAppHarness(
      tester,
      bridge: bridge,
      seed: seedW01,
      settle: false,
    );
    await tester.pump();
    await tester.pump();
    await tester.tap(_tile(FavoriteIcon.home), warnIfMissed: false);
    await tester.pump();
    expect(h.bridge.callCount('startTrip'), 0);
    bridge.currentTripGate!.complete();
    await tester.pumpAndSettle();
    expect(_isOn(tester, FavoriteIcon.home), isFalse);
  });

  testWidgets('FW10 trip started from screen 3 for a route: switch on', (
    tester,
  ) async {
    await pumpAppHarness(
      tester,
      bridge: FakeCoreBridge(
        active: activeTrip(destinationName: kHomeAddress.name),
      ),
      seed: (c) async {
        await seedW01(c);
        await c
            .read(tripsRepositoryProvider)
            .insertStarted(
              sampleRecord(id: 'trip-1', destination: kHomeAddress),
            );
      },
    );
    expect(_isOn(tester, FavoriteIcon.home), isTrue);
  });

  testWidgets('FW13 at the limit "Thêm tuyến" is hidden', (tester) async {
    await pumpAppHarness(
      tester,
      seed: (c) => seedData(
        c,
        routes: [
          for (var i = 0; i < kMaxFavoriteRoutes; i++)
            FavoriteRouteInput(
              icon: FavoriteIcon.star,
              destination: TripDestination(
                name: 'Ga $i',
                lat: 10 + i * 0.1,
                lng: 106,
                kind: DestinationKind.train,
              ),
            ),
        ],
      ),
    );
    expect(find.byType(FavoriteRouteTile), findsNWidgets(kMaxFavoriteRoutes));
    expect(find.text('Thêm tuyến'), findsNothing);
  });
}
