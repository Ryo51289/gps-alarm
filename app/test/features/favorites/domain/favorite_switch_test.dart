// T47 FS01-FS09, FU06, FT01: FavoriteSwitch over a fake bridge.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/core/bridge/core_bridge.dart';
import 'package:napstop/core/preferences/alarm_preferences.dart';
import 'package:napstop/core/preferences/preferences_repository.dart';
import 'package:napstop/core/preferences/trip_settings.dart';
import 'package:napstop/core/telemetry/remote_config/engine_params_override.dart';
import 'package:napstop/core/trip/data/favorite_routes_repository.dart';
import 'package:napstop/core/trip/domain/favorite_route.dart';
import 'package:napstop/core/trip/domain/trip_destination.dart';
import 'package:napstop/core/trip/domain/trip_draft.dart';
import 'package:napstop/features/alarm_settings/domain/trip_config_builder.dart';
import 'package:napstop/features/alarm_settings/domain/trip_starter.dart';
import 'package:napstop/features/favorites/domain/favorite_logic.dart';
import 'package:napstop/features/favorites/domain/favorite_switch.dart';
import 'package:napstop/features/onboarding/domain/start_check.dart';

import '../../../helpers/fake_core_bridge.dart';
import '../../../helpers/fake_key_value_store.dart';
import '../../../helpers/trip_fixtures.dart';
import '../../alarm_settings/helpers/alarm_settings_fakes.dart';

const _id = '0b9f4f6e-1c2d-4e5f-8a9b-0c1d2e3f4a5b';

/// Records [markUsed]; nothing else is used by FavoriteSwitch.
class _Routes implements FavoriteRoutesRepository {
  final List<(String, int)> used = [];

  @override
  Future<void> markUsed(String id, int atMs) async => used.add((id, atMs));

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

final class _Setup {
  new({
    FakeCoreBridge? bridge,
    EngineParamsOverride params = EngineParamsOverride.defaults,
    Duration timeout = kStartTripTimeout,
  }) : bridge = bridge ?? FakeCoreBridge() {
    trips = FakeTripsRepository(this.bridge.calls);
    reader = FakeEngineParamsReader(params);
    starter = TripStarter(
      bridge: this.bridge,
      trips: trips,
      reporter: reporter,
      newTripId: () => _id,
      nowMs: () => 1700000000000,
      startTimeout: timeout,
    );
    sw = FavoriteSwitch(
      bridge: this.bridge,
      starter: starter,
      prefs: PreferencesRepository(store),
      params: reader,
      routes: routes,
      nowMs: () => 42,
      delay: (d) async {
        delays.add(d);
        onDelay?.call();
      },
    );
  }

  final FakeCoreBridge bridge;
  final RecordingReporter reporter = RecordingReporter();
  final FakeKeyValueStore store = FakeKeyValueStore();
  final _Routes routes = _Routes();
  final List<Duration> delays = [];

  /// Runs on each poll delay of a switch.
  void Function()? onDelay;
  late final FakeTripsRepository trips;
  late final FakeEngineParamsReader reader;
  late final TripStarter starter;
  late final FavoriteSwitch sw;
}

FavoriteRoute _route({
  TripDestination destination = kGaDongHoi,
  TripSettings? settings,
}) => FavoriteRoute(
  id: 'r1',
  position: 0,
  icon: FavoriteIcon.home,
  destination: destination,
  createdAtMs: 1,
  updatedAtMs: 1,
  settings: settings,
);

const _own = TripSettings(
  mode: AlarmModeMsg.time,
  distanceThresholdM: 1000,
  timeThresholdMin: 30,
  preAlertEnabled: false,
  alarmStyle: AlarmStyle.vibrateOnly,
  dismissMethod: DismissMethodMsg.math,
  smartTargetMin: 10,
);

BridgeException _bridgeError(BridgeErrorCode code, {Object? details}) =>
    BridgeException(code, rawCode: code.wire, details: details);

void main() {
  test(
    'FS01 prepare → start: one startTrip, favorite_switch row, used',
    () async {
      final s = _Setup();
      final prep = await s.sw.prepare(_route());
      expect(prep, isA<PrepReady>());
      final ready = prep as PrepReady;
      expect(ready.warnings, isEmpty);
      expect(ready.request.draft.source, DestinationSource.favoriteSwitch);
      expect(s.bridge.calls, [
        'permissionStatus',
        'deviceInfo',
        'deviceStatus',
      ]);
      final outcome = await s.sw.start(ready);
      expect(outcome, isA<StartSucceeded>());
      expect(s.bridge.callCount('startTrip'), 1);
      expect(s.bridge.callCount('stopTrip'), 0);
      expect(s.trips.rows[_id]!.source, DestinationSource.favoriteSwitch);
      expect(s.routes.used, [('r1', 42)]);
      expect(
        s.reporter.startedFacts.single.destSource,
        DestinationSource.favoriteSwitch,
      );
    },
  );

  test('FS02 missing precise → blocked, no native start, no report', () async {
    final s = _Setup(
      bridge: FakeCoreBridge(
        permissions: androidPermissions(precise: PermissionStateMsg.denied),
      ),
    );
    final prep = await s.sw.prepare(_route());
    expect((prep as PrepBlocked).missing, [StartRequirement.precise]);
    expect(s.bridge.callCount('startTrip'), 0);
    expect(s.bridge.callCount('stopTrip'), 0);
    expect(s.reporter.blockedEvents, isEmpty);
  });

  test(
    'FS03 broken coordinates → invalidDestination, no native call',
    () async {
      final s = _Setup();
      final prep = await s.sw.prepare(
        _route(
          destination: const TripDestination(
            name: 'Ga X',
            lat: double.nan,
            lng: 106,
            kind: DestinationKind.train,
          ),
        ),
      );
      expect((prep as PrepFailed).error, StartError.invalidDestination);
      expect(s.bridge.callCount('startTrip'), 0);
      expect(s.bridge.callCount('deviceStatus'), 0);
    },
  );

  test('FS04 engine params read exactly once per start', () async {
    final s = _Setup(
      params: const EngineParamsOverride(
        json: '{"smartTargetS":999}',
        id: 'abcdef01',
      ),
    );
    final prep = await s.sw.prepare(_route()) as PrepReady;
    await s.sw.start(prep);
    expect(s.reader.calls, 1);
    expect(prep.request.engineParams.id, 'abcdef01');
  });

  test('FU06 / FT01 config equals the one of screen 3', () async {
    for (final settings in [null, _own, TripSettings.defaults]) {
      final s = _Setup();
      final route = _route(settings: settings);
      final prep = await s.sw.prepare(route) as PrepReady;
      await s.sw.start(prep);
      final sent = s.bridge.startTripCalls.single;
      final screen3 = buildTripConfig(
        tripId: _id,
        draft: const TripDraft(
          destination: kGaDongHoi,
          source: DestinationSource.station,
        ),
        settings: (settings ?? TripSettings.defaults).normalized(),
        prefs: AlarmPreferences.defaults,
        engineParamsJson: null,
      );
      expect(sent.config.encode(), screen3.encode(), reason: '$settings');
      expect(sent.destLat, kGaDongHoi.lat);
      expect(sent.destLng, kGaDongHoi.lng);
    }
  });

  test(
    'FU05 a defaults route uses the stored defaults (T46 smart 10)',
    () async {
      final s = _Setup();
      await PreferencesRepository(s.store)
          .saveTripDefaults(TripSettings.defaults.copyWith(smartTargetMin: 10));
      final prep = await s.sw.prepare(_route()) as PrepReady;
      expect(prep.request.settings.smartTargetMin, 10);
    },
  );

  test('D4 warnings: low battery and silenced alarm', () async {
    final s = _Setup(
      bridge: FakeCoreBridge(
        deviceStatusValue: deviceStatusMsg(batteryPct: 4, alarmMuted: true),
      ),
    );
    final prep = await s.sw.prepare(_route()) as PrepReady;
    expect(prep.warnings, [
      const LowBatteryWarning(4),
      const AlarmSilencedWarning(),
    ]);
  });

  test('FS05 switch: stop old → poll → start new', () async {
    final s = _Setup(bridge: FakeCoreBridge(active: activeTrip()));
    final prep = await s.sw.prepare(_route()) as PrepReady;
    s.bridge.calls.clear();
    // Native still reports the old trip for two polls.
    var polls = 0;
    s.onDelay = () {
      if (++polls == 2) {
        s.bridge.active = null;
      }
    };
    final outcome = await s.sw.switchTo('trip-1', prep);
    expect(outcome, isA<SwitchStarted>());
    expect(s.bridge.stopTripCalls, ['trip-1']);
    expect(s.bridge.calls.indexOf('stopTrip'), 0);
    expect(s.bridge.calls.last, 'startTrip');
    expect(s.bridge.callCount('startTrip'), 1);
    expect(s.delays, [kSwitchStopPoll, kSwitchStopPoll]);
    expect(s.routes.used, [('r1', 42)]);
  });

  test('FS05b another trip appears meanwhile: never two trips', () async {
    final s = _Setup(bridge: FakeCoreBridge(active: activeTrip()));
    final prep = await s.sw.prepare(_route()) as PrepReady;
    s.onDelay = () => s.bridge.active = activeTrip(tripId: 'trip-2');
    expect(await s.sw.switchTo('trip-1', prep), isA<SwitchOldStillRunning>());
    expect(s.bridge.callCount('startTrip'), 0);
  });

  test('FS06 old trip still running after 5 s: no start', () async {
    final s = _Setup(bridge: FakeCoreBridge(active: activeTrip()));
    final prep = await s.sw.prepare(_route()) as PrepReady;
    final outcome = await s.sw.switchTo('trip-1', prep);
    expect(outcome, isA<SwitchOldStillRunning>());
    expect(s.bridge.callCount('startTrip'), 0);
    expect(
      s.delays.fold<Duration>(Duration.zero, (a, b) => a + b),
      kSwitchStopWait,
    );
  });

  test('FS07 stopTrip throws: StopFailed, no start', () async {
    final s = _Setup(bridge: FakeCoreBridge(active: activeTrip()))
      ..bridge.stopTripError = channelError();
    final prep = await s.sw.prepare(_route()) as PrepReady;
    expect(await s.sw.switchTo('trip-1', prep), isA<SwitchStopFailed>());
    expect(s.bridge.callCount('startTrip'), 0);
  });

  test('FS08 stopped, then startTrip permission-missing: blocked', () async {
    final s = _Setup(bridge: FakeCoreBridge(active: activeTrip()));
    final prep = await s.sw.prepare(_route()) as PrepReady;
    s.onDelay = () => s.bridge.active = null;
    s.bridge.startTripError = _bridgeError(
      BridgeErrorCode.permissionMissing,
      details: ['location'],
    );
    final outcome = await s.sw.switchTo('trip-1', prep);
    final inner = (outcome as SwitchNewNotStarted).outcome;
    expect((inner as StartBlocked).missing, [StartRequirement.location]);
    expect(s.trips.rows, isEmpty);
    expect(s.routes.used, isEmpty);
  });

  test('FS09 start timed out, tap again: no second startTrip', () async {
    final s = _Setup(timeout: const Duration(milliseconds: 20))
      ..bridge.startTripGate = Completer<void>();
    final prep = await s.sw.prepare(_route()) as PrepReady;
    expect((await s.sw.start(prep) as StartFailed).error, StartError.timeout);
    final again = await s.sw.prepare(_route()) as PrepReady;
    expect((await s.sw.start(again) as StartFailed).error, StartError.timeout);
    expect(s.bridge.callCount('startTrip'), 1);
  });

  test('stop: ok / error', () async {
    final s = _Setup(bridge: FakeCoreBridge(active: activeTrip()));
    expect(await s.sw.stop('trip-1'), StopOutcome.stopped);
    s.bridge.stopTripError = channelError();
    expect(await s.sw.stop('trip-1'), StopOutcome.failed);
  });

  test('toString of outcomes prints no names', () {
    for (final t in [
      const PrepBlocked([StartRequirement.location]).toString(),
      const PrepFailed(StartError.generic).toString(),
      const SwitchStarted('x').toString(),
      const SwitchNewNotStarted(StartFailed(StartError.generic)).toString(),
    ]) {
      expect(t, isNot(contains('Đồng Hới')));
    }
  });
}
