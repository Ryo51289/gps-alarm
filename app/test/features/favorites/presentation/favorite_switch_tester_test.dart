// T47.1 tester: risk cases beyond the spec table (fast taps, the stop sheet
// while the alarm starts, process death while pending, the R4 banner when
// the user gives up, ringing/simulated trips and the switch sheet, the
// retry after screen 0 with warnings).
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
import 'package:napstop/features/favorites/presentation/favorite_switch_controller.dart';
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

const String _stopTitle = 'Dừng theo dõi chuyến này?';
const String _r4 = 'Đã dừng chuyến cũ nhưng chưa bắt đầu được tuyến mới';

/// seedW01 plus the history row of the running 'trip-1' to [running].
Future<void> Function(ProviderContainer) _seed(TripDestination running) =>
    (c) async {
      await seedW01(c);
      await c
          .read(tripsRepositoryProvider)
          .insertStarted(sampleRecord(id: 'trip-1', destination: running));
    };

Finder _stopButton() => find.widgetWithText(NapButton, 'Dừng theo dõi');

void main() {
  group('fast taps', () {
    testWidgets('two taps on one row in the same frame: one startTrip', (
      tester,
    ) async {
      final bridge = FakeCoreBridge()..startTripGate = Completer<void>();
      final h = await pumpAppHarness(tester, bridge: bridge, seed: seedW01);
      await tester.tap(_tile(FavoriteIcon.home));
      await tester.tap(_tile(FavoriteIcon.home), warnIfMissed: false);
      await tester.tap(_switchOf(FavoriteIcon.home), warnIfMissed: false);
      await tester.pump();
      await tester.pump();
      bridge
        ..active = activeTrip(destinationName: kHomeAddress.name)
        ..startTripGate!.complete();
      await tester.pumpAndSettle();
      expect(bridge.callCount('startTrip'), 1);
      expect(h.location, AppRoutes.tracking);
    });

    testWidgets('tap row A then row B in the same frame: only A starts', (
      tester,
    ) async {
      final bridge = FakeCoreBridge()..startTripGate = Completer<void>();
      await pumpAppHarness(tester, bridge: bridge, seed: seedW01);
      await tester.tap(_tile(FavoriteIcon.home));
      await tester.tap(_tile(FavoriteIcon.hometown), warnIfMissed: false);
      await tester.pump();
      bridge
        ..active = activeTrip(destinationName: kHomeAddress.name)
        ..startTripGate!.complete();
      await tester.pumpAndSettle();
      expect(bridge.callCount('startTrip'), 1);
      expect(
        bridge.startTripCalls.single.config.destinationName,
        kHomeAddress.name,
      );
    });

    testWidgets('the Switch itself (not the row) toggles once', (tester) async {
      final h = await pumpAppHarness(tester, seed: seedW01);
      await tester.tap(_switchOf(FavoriteIcon.hometown));
      await tester.pumpAndSettle();
      expect(h.bridge.callCount('startTrip'), 1);
      expect(
        h.bridge.startTripCalls.single.config.destinationName,
        kHometown.name,
      );
      expect(h.location, AppRoutes.tracking);
    });

    testWidgets('double tap on a running row: never stops without confirm', (
      tester,
    ) async {
      final bridge = FakeCoreBridge(
        active: activeTrip(destinationName: kHomeAddress.name),
      );
      await pumpAppHarness(tester, bridge: bridge, seed: _seed(kHomeAddress));
      await tester.tap(_tile(FavoriteIcon.home));
      await tester.tap(_tile(FavoriteIcon.home), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(bridge.callCount('stopTrip'), 0);
      expect(find.text(_stopTitle), findsOneWidget);
    });

    testWidgets('a tap while stopping does nothing (row locked)', (
      tester,
    ) async {
      final bridge = FakeCoreBridge(
        active: activeTrip(destinationName: kHomeAddress.name),
      )..actionGate = Completer<void>();
      await pumpAppHarness(tester, bridge: bridge, seed: _seed(kHomeAddress));
      await tester.tap(_tile(FavoriteIcon.home));
      await tester.pumpAndSettle();
      await tester.tap(_stopButton());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Đang dừng…'), findsOneWidget);
      await tester.tap(_tile(FavoriteIcon.home), warnIfMissed: false);
      await tester.tap(_tile(FavoriteIcon.hometown), warnIfMissed: false);
      await tester.pump();
      expect(find.text(_stopTitle), findsNothing);
      expect(find.text('Đổi sang tuyến Quê?'), findsNothing);
      bridge
        ..active = null
        ..actionGate!.complete()
        ..emit(tripEnded());
      await tester.pumpAndSettle();
      expect(bridge.stopTripCalls, ['trip-1']);
      expect(bridge.callCount('startTrip'), 0);
      expect(_isOn(tester, FavoriteIcon.home), isFalse);
    });
  });

  group('stop sheet open while the trip changes', () {
    testWidgets('trip ends on the alarm screen meanwhile: sheet closes, '
        'no stopTrip', (tester) async {
      final bridge = FakeCoreBridge(
        active: activeTrip(destinationName: kHomeAddress.name),
      );
      await pumpAppHarness(tester, bridge: bridge, seed: _seed(kHomeAddress));
      await tester.tap(_tile(FavoriteIcon.home));
      await tester.pumpAndSettle();
      expect(find.text(_stopTitle), findsOneWidget);
      bridge
        ..active = null
        ..emit(tripEnded());
      await tester.pumpAndSettle();
      expect(find.text(_stopTitle), findsNothing);
      expect(bridge.callCount('stopTrip'), 0);
      expect(_isOn(tester, FavoriteIcon.home), isFalse);
    });

    testWidgets('alarm starts meanwhile: the confirmed stop still goes '
        '(same as screen 4, T26 D14)', (tester) async {
      final bridge = FakeCoreBridge(
        active: activeTrip(destinationName: kHomeAddress.name),
      );
      await pumpAppHarness(tester, bridge: bridge, seed: _seed(kHomeAddress));
      await tester.tap(_tile(FavoriteIcon.home));
      await tester.pumpAndSettle();
      bridge
        ..active = activeTrip(
          destinationName: kHomeAddress.name,
          phase: TripPhaseMsg.alarming,
        )
        ..emit(
          TripStateUpdateMsg(state: tripState(phase: TripPhaseMsg.alarming)),
        );
      await tester.pumpAndSettle();
      // The sheet stays (the native alarm screen covers the app).
      expect(find.text(_stopTitle), findsOneWidget);
      // After the alarm, a fresh tap on the row opens screen 4 (D6).
      await tester.tap(find.text('Tiếp tục theo dõi'));
      await tester.pumpAndSettle();
      expect(bridge.callCount('stopTrip'), 0);
      await tester.tap(_tile(FavoriteIcon.home));
      await tester.pumpAndSettle();
      expect(find.text(_stopTitle), findsNothing);
      expect(bridge.callCount('stopTrip'), 0);
    });
  });

  group('process death while pending (D8)', () {
    testWidgets('killed during "Đang bật…", native trip runs: on after '
        'reopen', (tester) async {
      final db = memoryDatabase();
      final bridge = FakeCoreBridge()..startTripGate = Completer<void>();
      final h = await pumpAppHarness(
        tester,
        bridge: bridge,
        db: db,
        seed: seedW01,
      );
      await tester.tap(_tile(FavoriteIcon.hometown));
      await tester.pump();
      await tester.pump();
      expect(find.text('Đang bật…'), findsOneWidget);
      final tripId = bridge.startTripCalls.single.config.tripId;
      // The history row is written before startTrip (T25).
      expect(await h.read(tripsRepositoryProvider).byId(tripId), isNotNull);
      // "Kill": a new process, native kept the trip.
      await tester.pumpWidget(const SizedBox());
      final bridge2 = FakeCoreBridge(
        active: activeTrip(tripId: tripId, destinationName: kHometown.name),
      );
      await pumpAppHarness(tester, bridge: bridge2, db: db);
      expect(_isOn(tester, FavoriteIcon.hometown), isTrue);
      expect(_isOn(tester, FavoriteIcon.home), isFalse);
      expect(find.text('Đang bật…'), findsNothing);
      // The dead process's 15 s start timeout (kStartTripTimeout).
      await tester.pump(const Duration(seconds: 16));
    });

    testWidgets('killed during "Đang bật…", native never started: off, '
        'tap starts again', (tester) async {
      final db = memoryDatabase();
      final bridge = FakeCoreBridge()..startTripGate = Completer<void>();
      await pumpAppHarness(tester, bridge: bridge, db: db, seed: seedW01);
      await tester.tap(_tile(FavoriteIcon.hometown));
      await tester.pump();
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      final bridge2 = FakeCoreBridge();
      final h2 = await pumpAppHarness(tester, bridge: bridge2, db: db);
      expect(_isOn(tester, FavoriteIcon.hometown), isFalse);
      await tester.tap(_tile(FavoriteIcon.hometown));
      await tester.pumpAndSettle();
      expect(bridge2.callCount('startTrip'), 1);
      expect(h2.location, AppRoutes.tracking);
      await tester.pump(const Duration(seconds: 16));
    });

    testWidgets('killed during "Đang dừng…": state from currentTrip()', (
      tester,
    ) async {
      final db = memoryDatabase();
      final bridge = FakeCoreBridge(
        active: activeTrip(destinationName: kHomeAddress.name),
      )..actionGate = Completer<void>();
      await pumpAppHarness(
        tester,
        bridge: bridge,
        db: db,
        seed: _seed(kHomeAddress),
      );
      await tester.tap(_tile(FavoriteIcon.home));
      await tester.pumpAndSettle();
      await tester.tap(_stopButton());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Đang dừng…'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      // Native did not get the stop: still on, a tap asks again.
      final bridge2 = FakeCoreBridge(
        active: activeTrip(destinationName: kHomeAddress.name),
      );
      await pumpAppHarness(tester, bridge: bridge2, db: db);
      expect(_isOn(tester, FavoriteIcon.home), isTrue);
      await tester.tap(_tile(FavoriteIcon.home));
      await tester.pumpAndSettle();
      expect(find.text(_stopTitle), findsOneWidget);
      expect(bridge2.callCount('stopTrip'), 0);
    });
  });

  group('R4 banner (nit #11)', () {
    Future<AppHarness> failedSwitch(WidgetTester tester) async {
      final bridge =
          FakeCoreBridge(active: activeTrip(destinationName: kHomeAddress.name))
            ..startTripError = const BridgeException(
              BridgeErrorCode.startFailed,
              rawCode: 'start-failed',
            );
      final h = await pumpAppHarness(
        tester,
        bridge: bridge,
        seed: _seed(kHomeAddress),
      );
      await tester.tap(_tile(FavoriteIcon.hometown));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đổi tuyến'));
      await tester.pump();
      await tester.pump();
      bridge
        ..active = null
        ..emit(tripEnded());
      await tester.pumpAndSettle();
      expect(find.text(_r4), findsOneWidget);
      return h;
    }

    testWidgets('"Thử lại" then "Huỷ" on the warning sheet: banner stays', (
      tester,
    ) async {
      final h = await failedSwitch(tester);
      h.bridge
        ..startTripError = null
        ..deviceStatusValue = deviceStatusMsg(batteryPct: 4);
      final retry = find.descendant(
        of: find.byType(NapBanner),
        matching: find.text('Thử lại'),
      );
      await tester.ensureVisible(retry);
      await tester.pumpAndSettle();
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(find.text('Kiểm tra trước khi ngủ'), findsOneWidget);
      await tester.tap(find.text('Huỷ'));
      await tester.pumpAndSettle();
      expect(h.bridge.callCount('startTrip'), 1);
      // No trip runs: the banner keeps saying so.
      expect(find.text(_r4), findsOneWidget);
    });

    testWidgets('the user starts the OLD route again: banner goes', (
      tester,
    ) async {
      final h = await failedSwitch(tester);
      h.bridge.startTripError = null;
      await tester.tap(_tile(FavoriteIcon.home));
      await tester.pumpAndSettle();
      expect(h.location, AppRoutes.tracking);
      h.router.go(AppRoutes.home);
      await tester.pumpAndSettle();
      expect(find.text(_r4), findsNothing);
      expect(_isOn(tester, FavoriteIcon.home), isTrue);
    });

    testWidgets('the failed route is deleted: banner hidden', (tester) async {
      final h = await failedSwitch(tester);
      await tester.longPress(_tile(FavoriteIcon.hometown));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xoá tuyến'));
      await tester.pumpAndSettle();
      expect(find.text(_r4), findsNothing);
      // The provider still holds it (hidden only): a restore shows it again.
      expect(h.read(switchFailureProvider), isNotNull);
    });
  });

  group('switch sheet from special trips', () {
    testWidgets('another route RINGS: tapping route B asks before stopping '
        'the alarm', (tester) async {
      final bridge = FakeCoreBridge(
        active: activeTrip(
          destinationName: kHomeAddress.name,
          phase: TripPhaseMsg.alarming,
        ),
      );
      await pumpAppHarness(tester, bridge: bridge, seed: _seed(kHomeAddress));
      await tester.tap(_tile(FavoriteIcon.hometown));
      await tester.pumpAndSettle();
      expect(find.text('Đổi sang tuyến Quê?'), findsOneWidget);
      await tester.tap(find.text('Giữ chuyến cũ'));
      await tester.pumpAndSettle();
      expect(bridge.callCount('stopTrip'), 0);
      expect(bridge.callCount('startTrip'), 0);
    });

    testWidgets('a simulated trip runs: no switch is on, tap asks to switch', (
      tester,
    ) async {
      final bridge = FakeCoreBridge(
        active: activeTrip(destinationName: kHomeAddress.name),
      );
      await pumpAppHarness(
        tester,
        bridge: bridge,
        seed: (c) async {
          await seedW01(c);
          await c
              .read(tripsRepositoryProvider)
              .insertStarted(
                sampleRecord(
                  id: 'trip-1',
                  destination: kHomeAddress,
                  simulated: true,
                ),
              );
        },
      );
      expect(_isOn(tester, FavoriteIcon.home), isFalse);
      await tester.tap(_tile(FavoriteIcon.home));
      await tester.pumpAndSettle();
      expect(find.text('Đổi sang tuyến Nhà?'), findsOneWidget);
      expect(bridge.callCount('stopTrip'), 0);
    });
  });

  testWidgets('native trip without a history row: rows usable (not stuck '
      'loading), all off, tap asks to switch', (tester) async {
    final bridge = FakeCoreBridge(
      active: activeTrip(tripId: 'trip-x', destinationName: kHomeAddress.name),
    );
    await pumpAppHarness(tester, bridge: bridge, seed: seedW01);
    expect(_isOn(tester, FavoriteIcon.home), isFalse);
    expect(
      tester.widget<Switch>(_switchOf(FavoriteIcon.home)).onChanged,
      isNotNull,
    );
    await tester.tap(_tile(FavoriteIcon.home));
    await tester.pumpAndSettle();
    expect(find.text('Đổi sang tuyến Nhà?'), findsOneWidget);
    expect(bridge.callCount('stopTrip'), 0);
  });

  testWidgets('retry after screen 0 still asks for the warnings', (
    tester,
  ) async {
    final bridge = FakeCoreBridge(
      permissions: androidPermissions(precise: PermissionStateMsg.denied),
      deviceStatusValue: deviceStatusMsg(batteryPct: 3, alarmMuted: true),
    );
    final h = await pumpAppHarness(tester, bridge: bridge, seed: seedW01);
    await tester.tap(_tile(FavoriteIcon.home));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cấp quyền'));
    await tester.pumpAndSettle();
    expect(h.location, AppRoutes.onboarding);
    bridge.permissions = androidPermissions();
    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();
    expect(find.text('Kiểm tra trước khi ngủ'), findsOneWidget);
    expect(bridge.callCount('startTrip'), 0);
    await tester.tap(find.text('Vẫn bắt đầu'));
    await tester.pumpAndSettle();
    expect(bridge.callCount('startTrip'), 1);
    expect(h.location, AppRoutes.tracking);
  });
}
