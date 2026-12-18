// T47 review round 1 #1, #2, #3, #4, #7, #8: the retry after screen 0, the
// failure branches of a switch (R4 red banner, tripActive, old trip still
// running, stop failed), FT03 and the ringing hint.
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
import 'package:napstop/features/history/data/history_sync.dart';

import '../../../helpers/app_harness.dart';
import '../../../helpers/fake_core_bridge.dart';
import '../../../helpers/trip_fixtures.dart';

Finder _tile(FavoriteIcon icon) => find.byWidgetPredicate(
  (w) => w is FavoriteRouteTile && w.route.icon == icon,
);

bool _isOn(WidgetTester tester, FavoriteIcon icon) => tester
    .widget<Switch>(
      find.descendant(of: _tile(icon), matching: find.byType(Switch)),
    )
    .value;

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

const String _blockedTitle = 'Chưa thể bắt đầu theo dõi';
const String _r4 = 'Đã dừng chuyến cũ nhưng chưa bắt đầu được tuyến mới';
const String _oldRunning =
    'Chưa bắt đầu tuyến mới vì chuyến cũ chưa dừng xong. '
    'Thử lại sau vài giây.';

/// seedW01 plus the history row of the running trip 'trip-1' to [running].
Future<void> Function(ProviderContainer) _seed(TripDestination running) =>
    (c) async {
      await seedW01(c);
      await c
          .read(tripsRepositoryProvider)
          .insertStarted(sampleRecord(id: 'trip-1', destination: running));
    };

const BridgeException _generic = BridgeException(
  BridgeErrorCode.startFailed,
  rawCode: 'start-failed',
);

/// Home → Quê with home running; "Đổi tuyến"; native drops the old trip
/// right after the stop.
Future<void> _switchToHometown(WidgetTester tester, AppHarness h) async {
  await _tap(tester, _tile(FavoriteIcon.hometown));
  expect(find.text('Đổi sang tuyến Quê?'), findsOneWidget);
  await tester.tap(find.text('Đổi tuyến'));
  await tester.pump();
  await tester.pump();
  expect(h.bridge.stopTripCalls, ['trip-1']);
  h.bridge
    ..active = null
    ..emit(tripEnded());
  await tester.pumpAndSettle();
}

void main() {
  group('review #1: one retry after screen 0 (D4)', () {
    Future<AppHarness> blocked(
      WidgetTester tester, {
      ActiveTripMsg? active,
      Future<void> Function(ProviderContainer)? seed,
    }) async {
      final h = await pumpAppHarness(
        tester,
        bridge: FakeCoreBridge(
          active: active,
          permissions: androidPermissions(precise: PermissionStateMsg.denied),
        ),
        seed: seed ?? seedW01,
      );
      await _tap(
        tester,
        _tile(active == null ? FavoriteIcon.home : FavoriteIcon.hometown),
      );
      expect(find.text(_blockedTitle), findsOneWidget);
      await _tap(tester, find.text('Cấp quyền'));
      expect(h.location, AppRoutes.onboarding);
      return h;
    }

    testWidgets('granted on screen 0 → back: startTrip once, screen 4', (
      tester,
    ) async {
      final h = await blocked(tester);
      h.bridge.permissions = androidPermissions();
      await _tap(tester, find.byTooltip('Quay lại'));
      expect(h.bridge.callCount('startTrip'), 1);
      expect(
        h.bridge.startTripCalls.single.config.destinationName,
        kHomeAddress.name,
      );
      expect(h.location, AppRoutes.tracking);
    });

    testWidgets('still missing → back: no start, no second sheet', (
      tester,
    ) async {
      final h = await blocked(tester);
      await _tap(tester, find.byTooltip('Quay lại'));
      expect(h.location, AppRoutes.home);
      expect(find.text(_blockedTitle), findsNothing);
      expect(h.bridge.callCount('startTrip'), 0);
      expect(_isOn(tester, FavoriteIcon.home), isFalse);
      // Screen 0 was opened once.
      expect(find.text('Cấp quyền'), findsNothing);
    });

    testWidgets('another trip runs: after screen 0 the switch sheet asks', (
      tester,
    ) async {
      final h = await blocked(
        tester,
        active: activeTrip(destinationName: kHomeAddress.name),
        seed: _seed(kHomeAddress),
      );
      h.bridge.permissions = androidPermissions();
      await _tap(tester, find.byTooltip('Quay lại'));
      expect(find.text('Đổi sang tuyến Quê?'), findsOneWidget);
      expect(h.bridge.callCount('stopTrip'), 0);
      expect(h.bridge.callCount('startTrip'), 0);
      await _tap(tester, find.text('Giữ chuyến cũ'));
      expect(h.bridge.callCount('stopTrip'), 0);
    });
  });

  group('review #2 / #3b: R4 red banner', () {
    testWidgets('new route not started: banner, retry keeps it until a trip '
        'runs', (tester) async {
      final handle = tester.ensureSemantics();
      final bridge = FakeCoreBridge(
        active: activeTrip(destinationName: kHomeAddress.name),
      )..startTripError = _generic;
      final h = await pumpAppHarness(
        tester,
        bridge: bridge,
        seed: _seed(kHomeAddress),
      );
      await _switchToHometown(tester, h);
      expect(h.location, AppRoutes.home);
      expect(find.text(_r4), findsOneWidget);
      expect(
        tester.getSemantics(find.text(_r4)),
        isSemantics(isLiveRegion: true),
      );
      expect(_isOn(tester, FavoriteIcon.home), isFalse);
      expect(_isOn(tester, FavoriteIcon.hometown), isFalse);
      final failure = h.read(switchFailureProvider)!;
      expect(failure.kind, SwitchFailureKind.newNotStarted);
      expect(failure.stoppedTripId, 'trip-1');
      expect(failure.toString(), isNot(contains('Vinh')));

      // "Thử lại" fails again: the banner stays.
      await _tap(
        tester,
        find.descendant(
          of: find.byType(NapBanner),
          matching: find.text('Thử lại'),
        ),
      );
      expect(bridge.callCount('startTrip'), 2);
      expect(find.text(_r4), findsOneWidget);

      // "Thử lại" succeeds: screen 4; back on screen 1 no banner.
      bridge.startTripError = null;
      await _tap(
        tester,
        find.descendant(
          of: find.byType(NapBanner),
          matching: find.text('Thử lại'),
        ),
      );
      expect(bridge.callCount('startTrip'), 3);
      expect(h.location, AppRoutes.tracking);
      h.router.go(AppRoutes.home);
      await tester.pumpAndSettle();
      expect(find.text(_r4), findsNothing);
      expect(h.read(switchFailureProvider), isNull);
      expect(_isOn(tester, FavoriteIcon.hometown), isTrue);
      handle.dispose();
    });

    testWidgets('a trip started elsewhere clears the banner', (tester) async {
      final bridge = FakeCoreBridge(
        active: activeTrip(destinationName: kHomeAddress.name),
      )..startTripError = _generic;
      final h = await pumpAppHarness(
        tester,
        bridge: bridge,
        seed: _seed(kHomeAddress),
      );
      await _switchToHometown(tester, h);
      expect(find.text(_r4), findsOneWidget);
      bridge
        ..active = activeTrip(tripId: 'trip-9')
        ..emit(TripStateUpdateMsg(state: tripState(tripId: 'trip-9')));
      await tester.pumpAndSettle();
      expect(find.text(_r4), findsNothing);
    });

    testWidgets('#3a old trip still running after 5 s: red banner, no start', (
      tester,
    ) async {
      final bridge = FakeCoreBridge(
        active: activeTrip(destinationName: kHomeAddress.name),
      );
      final h = await pumpAppHarness(
        tester,
        bridge: bridge,
        seed: _seed(kHomeAddress),
      );
      await _tap(tester, _tile(FavoriteIcon.hometown));
      await tester.tap(find.text('Đổi tuyến'));
      // Native never drops the old trip: the poll gives up after 5 s.
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(bridge.stopTripCalls, ['trip-1']);
      expect(bridge.callCount('startTrip'), 0);
      expect(h.location, AppRoutes.home);
      expect(find.text(_oldRunning), findsOneWidget);
      expect(
        h.read(switchFailureProvider)!.kind,
        SwitchFailureKind.oldStillRunning,
      );
      // Still the old trip in the updates: the banner stays.
      bridge.emit(TripStateUpdateMsg(state: tripState()));
      await tester.pumpAndSettle();
      expect(find.text(_oldRunning), findsOneWidget);

      // The old trip ends; "Thử lại" now starts the route.
      bridge
        ..active = null
        ..emit(tripEnded());
      await tester.pumpAndSettle();
      await _tap(
        tester,
        find.descendant(
          of: find.byType(NapBanner),
          matching: find.text('Thử lại'),
        ),
      );
      expect(bridge.callCount('startTrip'), 1);
      expect(
        bridge.startTripCalls.single.config.destinationName,
        kHometown.name,
      );
      expect(h.location, AppRoutes.tracking);
    });

    testWidgets('stop fails: snack bar, nothing started, no banner', (
      tester,
    ) async {
      final bridge = FakeCoreBridge(
        active: activeTrip(destinationName: kHomeAddress.name),
      )..stopTripError = channelError();
      final h = await pumpAppHarness(
        tester,
        bridge: bridge,
        seed: _seed(kHomeAddress),
      );
      await _tap(tester, _tile(FavoriteIcon.hometown));
      await _tap(tester, find.text('Đổi tuyến'));
      expect(find.text('Chưa dừng được. Thử lại.'), findsOneWidget);
      expect(bridge.callCount('startTrip'), 0);
      expect(find.byType(NapBanner), findsNothing);
      expect(_isOn(tester, FavoriteIcon.home), isTrue);
      expect(h.read(switchFailureProvider), isNull);
    });

    testWidgets('tripActive unknown to screen 1 → switch sheet', (
      tester,
    ) async {
      final bridge = FakeCoreBridge();
      final h = await pumpAppHarness(tester, bridge: bridge, seed: seedW01);
      // A trip started elsewhere; screen 1 has not heard of it yet.
      bridge.active = activeTrip(tripId: 'trip-7');
      await _tap(tester, _tile(FavoriteIcon.home));
      expect(find.text('Đổi sang tuyến Nhà?'), findsOneWidget);
      expect(
        find.text(
          'Chuyến tới Ga Huế sẽ dừng. NapStop sẽ theo dõi tới '
          '${kHomeAddress.name}.',
        ),
        findsOneWidget,
      );
      await _tap(tester, find.text('Giữ chuyến cũ'));
      expect(bridge.callCount('stopTrip'), 0);
      expect(bridge.callCount('startTrip'), 0);
      expect(h.location, AppRoutes.home);
    });
  });

  testWidgets('FT03 off: stopTrip → TripEnded → switch off, row cancelled', (
    tester,
  ) async {
    final bridge = FakeCoreBridge();
    final h = await pumpAppHarness(tester, bridge: bridge, seed: seedW01);
    await _tap(tester, _tile(FavoriteIcon.home));
    expect(h.location, AppRoutes.tracking);
    final tripId = bridge.startTripCalls.single.config.tripId;
    h.router.go(AppRoutes.home);
    await tester.pumpAndSettle();
    expect(_isOn(tester, FavoriteIcon.home), isTrue);

    await _tap(tester, _tile(FavoriteIcon.home));
    await _tap(tester, find.widgetWithText(NapButton, 'Dừng theo dõi'));
    expect(bridge.stopTripCalls, [tripId]);
    bridge
      ..active = null
      ..emit(tripEnded(tripId: tripId));
    await tester.pumpAndSettle();
    expect(h.read(activeTripProvider).value, isNull);
    expect(_isOn(tester, FavoriteIcon.home), isFalse);
    // T28: the finished trip is pulled from native into the history.
    bridge.pending.add(tripEnded(tripId: tripId).trip);
    await h.read(historySyncProvider).sync();
    final row = (await h.read(tripsRepositoryProvider).byId(tripId))!;
    expect(row.source, DestinationSource.favoriteSwitch);
    expect(row.result, TripOutcomeMsg.cancelled);
  });

  testWidgets('review #8 ringing: the hint says a tap opens the trip', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpAppHarness(
      tester,
      bridge: FakeCoreBridge(
        active: activeTrip(
          destinationName: kHomeAddress.name,
          phase: TripPhaseMsg.alarming,
        ),
      ),
      seed: _seed(kHomeAddress),
    );
    expect(
      tester.getSemantics(_tile(FavoriteIcon.home)).hintOverrides?.onTapHint,
      'Chạm hai lần để mở chuyến đi',
    );
    expect(
      tester
          .getSemantics(_tile(FavoriteIcon.hometown))
          .hintOverrides
          ?.onTapHint,
      'Chạm hai lần để bắt đầu theo dõi',
    );
    handle.dispose();
  });
}
