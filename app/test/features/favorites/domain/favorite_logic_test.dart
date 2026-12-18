// T47 FU01-FU12: pure rules of the favorite route switch.
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/core/bridge/core_api.g.dart';
import 'package:napstop/core/preferences/trip_settings.dart';
import 'package:napstop/core/trip/data/favorite_routes_repository.dart';
import 'package:napstop/core/trip/domain/favorite_route.dart';
import 'package:napstop/core/trip/domain/trip_destination.dart';
import 'package:napstop/core/trip/domain/trip_record.dart';
import 'package:napstop/core/trip/trip_providers.dart';
import 'package:napstop/features/alarm_settings/domain/alarm_settings_params.dart';
import 'package:napstop/features/favorites/domain/favorite_logic.dart';
import 'package:napstop/features/monetization/domain/ad_decision.dart';
import 'package:napstop/features/monetization/domain/pro_feature.dart';

import '../../../helpers/fake_core_bridge.dart';
import '../../../helpers/trip_fixtures.dart';

FavoriteRoute route(
  String id,
  TripDestination d, {
  FavoriteIcon icon = FavoriteIcon.star,
  TripSettings? settings,
  String? label,
  VehicleKindMsg? vehicleHint,
  int position = 0,
}) => FavoriteRoute(
  id: id,
  position: position,
  icon: icon,
  destination: d,
  createdAtMs: 1,
  updatedAtMs: 1,
  label: label,
  settings: settings,
  vehicleHint: vehicleHint,
);

ActiveTripSummary active(TripPhaseMsg phase, {String id = 't1'}) =>
    ActiveTripSummary(tripId: id, destinationName: 'Ga Huế', phase: phase);

void main() {
  test('FU01 destinationKey: < 0.00005° same, ≥ 0.0001° different', () {
    const a = TripDestination(
      name: 'Ga A',
      lat: 17.47830,
      lng: 106.60030,
      kind: DestinationKind.train,
    );
    const near = TripDestination(
      name: 'Ga A',
      lat: 17.47834,
      lng: 106.60026,
      kind: DestinationKind.coach,
      detail: 'x',
    );
    const far = TripDestination(
      name: 'Ga A',
      lat: 17.47840,
      lng: 106.60030,
      kind: DestinationKind.train,
    );
    const renamed = TripDestination(
      name: 'Ga B',
      lat: 17.47830,
      lng: 106.60030,
      kind: DestinationKind.train,
    );
    expect(destinationKey(a), destinationKey(near));
    expect(destinationKey(a), isNot(destinationKey(far)));
    expect(destinationKey(a), isNot(destinationKey(renamed)));
    // latestPerDestination uses the same key.
    final records = [
      sampleRecord(id: '1', destination: a),
      sampleRecord(id: '2', destination: near),
      sampleRecord(id: '3', destination: far),
    ];
    expect(latestPerDestination(records).map((r) => r.id), ['1', '3']);
  });

  test('FU02 normalizeFavoriteLabel', () {
    expect(normalizeFavoriteLabel(null), isNull);
    expect(normalizeFavoriteLabel('  Về quê '), 'Về quê');
    expect(() => normalizeFavoriteLabel(''), throwsArgumentError);
    expect(() => normalizeFavoriteLabel('   '), throwsArgumentError);
    expect(normalizeFavoriteLabel('a' * 40), 'a' * 40);
    expect(() => normalizeFavoriteLabel('a' * 41), throwsArgumentError);
    // A surrogate pair at units 40-41 makes 41 UTF-16 units.
    expect(() => normalizeFavoriteLabel('${'a' * 39}😴'), throwsArgumentError);
    expect(normalizeFavoriteLabel('${'a' * 38}😴'), hasLength(40));
    expect(
      () => normalizeFavoriteLabel('   '),
      throwsA(
        isA<ArgumentError>().having((e) => '$e', 's', isNot(contains('   '))),
      ),
    );
  });

  test('FU03 canAddFavorite', () {
    expect([2, 3, 9, 10].map((c) => canAddFavorite(c, proUnlocked: false)), [
      true,
      false,
      false,
      false,
    ]);
    expect([2, 3, 9, 10].map((c) => canAddFavorite(c, proUnlocked: true)), [
      true,
      true,
      true,
      false,
    ]);
  });

  test('FU04 gates off, status unknown → 10 routes', () {
    expect(kProGatesEnforced, isFalse);
    final unlocked = isProFeatureUnlocked(
      ProFeature.unlimitedSavedPlaces,
      status: ProStatus.unknown,
    );
    expect(unlocked, isTrue);
    expect(favoriteLimit(proUnlocked: unlocked), kMaxFavoriteRoutes);
    expect(favoriteLimit(proUnlocked: false), kFreeFavoriteRoutes);
  });

  test('FU05 defaults route follows the current defaults (T46)', () {
    final f = route('a', kGaHue);
    final smart10 = TripSettings.defaults.copyWith(smartTargetMin: 10);
    expect(settingsForStart(f, smart10).mode, AlarmModeMsg.smart);
    expect(settingsForStart(f, smart10).smartTargetMin, 10);
    expect(
      settingsForStart(f, smart10.copyWith(smartTargetMin: 15)).smartTargetMin,
      15,
    );
  });

  test('FU05b own settings win and are normalized', () {
    final own = TripSettings.defaults.copyWith(
      mode: AlarmModeMsg.distance,
      distanceThresholdM: 1234,
    );
    final f = route('a', kGaHue, settings: own);
    final s = settingsForStart(f, TripSettings.defaults);
    expect(s.mode, AlarmModeMsg.distance);
    expect(s.distanceThresholdM, 1200);
  });

  test('FU07 draftOf: hint from kind or stored', () {
    final coach = draftOf(
      route('a', kBenXeMyDinh),
      DestinationSource.favoriteSwitch,
    );
    expect(coach.vehicleHint, VehicleKindMsg.coach);
    expect(coach.source, DestinationSource.favoriteSwitch);
    expect(coach.alarm, isNull);
    expect(
      draftOf(
        route('a', kBenXeMyDinh, vehicleHint: VehicleKindMsg.bus),
        DestinationSource.favorite,
      ).vehicleHint,
      VehicleKindMsg.bus,
    );
  });

  test('FU08 activeFavoriteId', () {
    final routes = [
      route('r1', kGaDongHoi),
      route('r2', kGaHue),
      route('r3', kBenXeMyDinh),
    ];
    expect(
      activeFavoriteId(routes, sampleRecord(id: 't', destination: kGaHue)),
      'r2',
    );
    expect(
      activeFavoriteId(
        routes,
        sampleRecord(id: 't', destination: kGaHue, simulated: true),
      ),
      isNull,
    );
    expect(activeFavoriteId(routes, null), isNull);
    expect(
      activeFavoriteId(routes, sampleRecord(id: 't', destination: kHometown)),
      isNull,
    );
  });

  test('FU09 quickStartWarnings', () {
    const p = AlarmSettingsParams.defaults;
    DeviceStatusMsg status({
      int pct = 80,
      bool charging = false,
      bool muted = false,
      InterruptionFilterMsg filter = InterruptionFilterMsg.all,
    }) => deviceStatusMsg(
      batteryPct: pct,
      charging: charging,
      alarmMuted: muted,
      interruptionFilter: filter,
    );
    final low = p.lowBatteryAlarmPct;
    expect(quickStartWarnings(null, p), isEmpty);
    expect(quickStartWarnings(status(pct: low), p), [LowBatteryWarning(low)]);
    expect(quickStartWarnings(status(pct: low, charging: true), p), isEmpty);
    expect(quickStartWarnings(status(pct: low + 1), p), isEmpty);
    expect(quickStartWarnings(status(muted: true), p), [
      const AlarmSilencedWarning(),
    ]);
    expect(quickStartWarnings(status(filter: InterruptionFilterMsg.none), p), [
      const AlarmSilencedWarning(),
    ]);
    expect(quickStartWarnings(status(pct: low, muted: true), p), [
      LowBatteryWarning(low),
      const AlarmSilencedWarning(),
    ]);
  });

  group('FU10 planSwitchTap', () {
    SwitchTapPlan plan({
      bool known = true,
      ActiveTripSummary? trip,
      String? activeId,
      String? pending,
    }) => planSwitchTap(
      id: 'r1',
      stateKnown: known,
      active: trip,
      activeFavoriteId: activeId,
      pendingId: pending,
    );

    test('unknown or pending → ignore', () {
      expect(plan(known: false), isA<PlanIgnore>());
      expect(plan(pending: 'r2'), isA<PlanIgnore>());
    });

    test('no trip → start', () => expect(plan(), isA<PlanStart>()));

    for (final phase in TripPhaseMsg.values.where(
      (p) => p != TripPhaseMsg.ended,
    )) {
      test('this route on, ${phase.name}', () {
        final p = plan(trip: active(phase), activeId: 'r1');
        if (kRingingPhases.contains(phase)) {
          expect(p, isA<PlanOpenTracking>());
        } else {
          expect(p, const PlanConfirmStop('t1'));
        }
      });
    }

    test('another trip (or simulated: no active route) → switch', () {
      const expected = PlanConfirmSwitch(
        currentTripId: 't1',
        currentName: 'Ga Huế',
      );
      expect(
        plan(trip: active(TripPhaseMsg.tracking), activeId: 'r2'),
        expected,
      );
      expect(plan(trip: active(TripPhaseMsg.tracking)), expected);
    });
  });

  test('FU11 switchStates', () {
    final routes = [route('r1', kGaDongHoi), route('r2', kGaHue)];
    Map<String, FavoriteSwitchState> s({
      bool known = true,
      String? activeId,
      FavoritePending? pending,
    }) => switchStates(
      routes: routes,
      stateKnown: known,
      activeFavoriteId: activeId,
      pending: pending,
    );
    expect(s(known: false).values.toSet(), {FavoriteSwitchState.loading});
    expect(s(), {'r1': FavoriteSwitchState.off, 'r2': FavoriteSwitchState.off});
    expect(s(activeId: 'r2'), {
      'r1': FavoriteSwitchState.off,
      'r2': FavoriteSwitchState.on,
    });
    expect(
      s(pending: const FavoritePending('r1', FavoritePendingKind.starting)),
      {'r1': FavoriteSwitchState.starting, 'r2': FavoriteSwitchState.disabled},
    );
    expect(
      s(
        activeId: 'r2',
        pending: const FavoritePending('r2', FavoritePendingKind.stopping),
      ),
      {'r1': FavoriteSwitchState.disabled, 'r2': FavoriteSwitchState.stopping},
    );
  });

  test('FU12 toString never prints names, labels or coordinates', () {
    final f = route('r1', kGaDongHoi, label: 'Nhà ngoại');
    final texts = [
      f.toString(),
      f.toInput().toString(),
      const FavoritePending('r1', FavoritePendingKind.starting).toString(),
      const PlanConfirmSwitch(
        currentTripId: 't1',
        currentName: 'Ga Đồng Hới',
      ).toString(),
      const PlanConfirmStop('t1').toString(),
      (id: 'r1', kind: FavoriteSaveKind.inserted).toString(),
    ];
    for (final t in texts) {
      expect(t, isNot(contains('Đồng Hới')), reason: t);
      expect(t, isNot(contains('ngoại')), reason: t);
      expect(t, isNot(contains('17.4')), reason: t);
      expect(t, isNot(contains('106.6')), reason: t);
    }
  });

  group('firstFreeIcon / saveFromPicker (T47 §4)', () {
    test('first free of home, hometown, work, else star', () {
      expect(firstFreeIcon(const []), FavoriteIcon.home);
      expect(
        firstFreeIcon([route('a', kGaHue, icon: FavoriteIcon.home)]),
        FavoriteIcon.hometown,
      );
      expect(
        firstFreeIcon([
          route('a', kGaHue, icon: FavoriteIcon.home),
          route('b', kGaDongHoi, icon: FavoriteIcon.hometown),
          route('c', kHometown, icon: FavoriteIcon.work),
        ]),
        FavoriteIcon.star,
      );
    });

    final own = TripSettings.defaults.copyWith(mode: AlarmModeMsg.time);
    final routes = [
      route(
        'h',
        kHomeAddress,
        icon: FavoriteIcon.home,
        settings: own,
        label: 'Nhà mình',
      ),
      route('s', kGaHue),
    ];

    test('filled slot: new destination, keeps name and settings', () {
      final p = saveFromPicker(routes, FavoriteIcon.home, kGaDongHoi);
      expect(p.id, 'h');
      expect(p.input.destination, kGaDongHoi);
      expect(p.input.settings, own);
      expect(p.input.label, 'Nhà mình');
      expect(p.input.icon, FavoriteIcon.home);
    });

    test('empty slot or "Tuyến khác": a new route with defaults', () {
      final p = saveFromPicker(routes, FavoriteIcon.work, kGaDongHoi);
      expect(p.id, isNull);
      expect(p.input.icon, FavoriteIcon.work);
      expect(p.input.settings, isNull);
      expect(saveFromPicker(routes, FavoriteIcon.star, kGaDongHoi).id, isNull);
    });

    test('destination already a route (D10): that route, icon moves', () {
      final p = saveFromPicker(routes, FavoriteIcon.work, kGaHue);
      expect(p.id, 's');
      expect(p.input.icon, FavoriteIcon.work);
      final star = saveFromPicker(routes, FavoriteIcon.star, kHomeAddress);
      expect(star.id, 'h');
      expect(star.input.icon, FavoriteIcon.home);
      expect(star.input.settings, own);
    });
  });
}
