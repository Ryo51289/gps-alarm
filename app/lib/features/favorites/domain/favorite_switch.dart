/// Start, stop and switch of a favorite route (T47 §3.3). Pure Dart: every
/// dependency is injected; the UI shows sheets between the steps.
///
/// PRIVACY: nothing here logs; no toString prints a name or coordinates.
library;

import 'package:meta/meta.dart';
import 'package:napstop/core/bridge/core_bridge.dart';
import 'package:napstop/core/preferences/preferences_repository.dart';
import 'package:napstop/core/telemetry/remote_config/engine_params_override.dart';
import 'package:napstop/core/trip/data/favorite_routes_repository.dart';
import 'package:napstop/core/trip/domain/favorite_route.dart';
import 'package:napstop/core/trip/domain/trip_destination.dart';
import 'package:napstop/features/alarm_settings/domain/alarm_settings_hints.dart';
import 'package:napstop/features/alarm_settings/domain/alarm_settings_params.dart';
import 'package:napstop/features/alarm_settings/domain/trip_config_builder.dart';
import 'package:napstop/features/alarm_settings/domain/trip_starter.dart';
import 'package:napstop/features/favorites/domain/favorite_logic.dart';
import 'package:napstop/features/onboarding/domain/start_check.dart';

/// Longest wait for the old trip to end before a switch starts the new one
/// (T47 D7).
const Duration kSwitchStopWait = Duration(seconds: 5);

/// How often the switch re-reads `currentTrip()` meanwhile.
const Duration kSwitchStopPoll = Duration(milliseconds: 250);

/// A valid trip id for the dry-run config check of [FavoriteSwitch.prepare];
/// never sent to native.
const String _kDryRunTripId = '00000000-0000-4000-8000-000000000000';

/// Result of [FavoriteSwitch.prepare].
@immutable
sealed class QuickStartPrep {
  const new();
}

/// Ready to start; [warnings] need a confirmation first when not empty.
final class PrepReady extends QuickStartPrep {
  const new(this.routeId, this.request, this.warnings);

  final String routeId;
  final StartRequest request;
  final List<QuickStartWarning> warnings;

  @override
  String toString() => 'PrepReady($warnings)';
}

/// Missing permissions; never empty.
final class PrepBlocked extends QuickStartPrep {
  const new(this.missing);

  final List<StartRequirement> missing;

  @override
  String toString() => 'PrepBlocked($missing)';
}

/// The config cannot be built ([StartError.invalidDestination]) or the
/// permissions cannot be read ([StartError.generic]).
final class PrepFailed extends QuickStartPrep {
  const new(this.error);

  final StartError error;

  @override
  String toString() => 'PrepFailed(${error.name})';
}

/// Result of [FavoriteSwitch.stop].
enum StopOutcome { stopped, failed }

/// Result of [FavoriteSwitch.switchTo].
@immutable
sealed class SwitchOutcome {
  const new();
}

final class SwitchStarted extends SwitchOutcome {
  const new(this.tripId);

  final String tripId;

  @override
  String toString() => 'SwitchStarted()';
}

/// `stopTrip` failed: the old trip still runs, nothing started.
final class SwitchStopFailed extends SwitchOutcome {
  const new();

  @override
  String toString() => 'SwitchStopFailed()';
}

/// The old trip did not end within [kSwitchStopWait]; the new one was not
/// started.
final class SwitchOldStillRunning extends SwitchOutcome {
  const new();

  @override
  String toString() => 'SwitchOldStillRunning()';
}

/// The old trip stopped but the new one did not start ([outcome] is a
/// [StartBlocked] or [StartFailed]): no trip runs now (T47 R4).
final class SwitchNewNotStarted extends SwitchOutcome {
  const new(this.outcome);

  final StartOutcome outcome;

  @override
  String toString() => 'SwitchNewNotStarted(${outcome.runtimeType})';
}

final class FavoriteSwitch {
  new({
    required this._bridge,
    required this._starter,
    required this._prefs,
    required this._params,
    required this._routes,
    required this._nowMs,
    this._stopWait = kSwitchStopWait,
    this._poll = kSwitchStopPoll,
    Future<void> Function(Duration)? delay,
  }) : _delay = delay ?? Future<void>.delayed;

  final CoreBridge _bridge;
  final TripStarter _starter;
  final PreferencesRepository _prefs;
  final EngineParamsReader _params;
  final FavoriteRoutesRepository _routes;
  final int Function() _nowMs;
  final Duration _stopWait;
  final Duration _poll;
  final Future<void> Function(Duration) _delay;

  /// Steps 1–3 of D7/D4: fresh permissions (`checkStart`), trip defaults and
  /// alarm preferences, engine params read ONCE, config build and
  /// `validateTripConfig` (dry run), `deviceStatus` → warnings. Never calls
  /// `startTrip`/`stopTrip` and never reports telemetry (only
  /// [TripStarter.start] does, so a block is not counted twice).
  Future<QuickStartPrep> prepare(FavoriteRoute f) async {
    final StartCheck check;
    try {
      final status = await _bridge.permissionStatus();
      final device = await _bridge.deviceInfo();
      check = checkStart(status, device);
    } on Object {
      return const PrepFailed(StartError.generic);
    }
    if (!check.canStart) {
      return PrepBlocked(check.missing);
    }

    final defaults = await _prefs.loadTripDefaults();
    final alarmPrefs = await _prefs.loadAlarmPreferences();
    final engineParams = _params.current();
    final params = AlarmSettingsParams.fromOverrideJson(engineParams.json);
    final settings = settingsForStart(f, defaults);
    final draft = draftOf(f, DestinationSource.favoriteSwitch);
    final config = buildTripConfig(
      tripId: _kDryRunTripId,
      draft: draft,
      settings: settings,
      prefs: alarmPrefs,
      engineParamsJson: engineParams.json,
    );
    final rule = validateTripConfig(
      config,
      draft.destination.lat,
      draft.destination.lng,
      null,
    );
    if (rule != null) {
      final invalidDestination =
          rule.startsWith('destLat') ||
          rule.startsWith('destLng') ||
          rule.startsWith('destinationName');
      return PrepFailed(
        invalidDestination ? StartError.invalidDestination : StartError.generic,
      );
    }

    DeviceStatusMsg? status;
    try {
      status = await _bridge.deviceStatus();
    } on Object {
      status = null;
    }
    return PrepReady(
      f.id,
      StartRequest(
        draft: draft,
        settings: settings,
        alarmPrefs: alarmPrefs,
        engineParams: engineParams,
        shortDistanceWarning:
            shortDistanceInfo(settings, draft.vehicleHint, params) != null,
      ),
      quickStartWarnings(status, params),
    );
  }

  /// [TripStarter.start]; a success marks the route used (errors ignored).
  Future<StartOutcome> start(PrepReady prep) async {
    final outcome = await _starter.start(prep.request);
    if (outcome is StartSucceeded) {
      try {
        await _routes.markUsed(prep.routeId, _nowMs());
      } on Object {
        // Statistics only.
      }
    }
    return outcome;
  }

  /// `stopTrip(tripId)`; any error → [StopOutcome.failed].
  Future<StopOutcome> stop(String tripId) async {
    try {
      await _bridge.stopTrip(tripId);
      return StopOutcome.stopped;
    } on Object {
      return StopOutcome.failed;
    }
  }

  /// The running trip now, or null (read errors: null).
  Future<ActiveTripMsg?> runningTrip() async {
    try {
      final trip = await _bridge.currentTrip();
      return trip == null || trip.state.phase == TripPhaseMsg.ended
          ? null
          : trip;
    } on Object {
      return null;
    }
  }

  /// D7: stop [currentTripId], wait (polling `currentTrip()` every [_poll],
  /// at most [_stopWait]) until no trip runs, then [start]. Call [prepare]
  /// first: after the stop, only a native error can still fail.
  Future<SwitchOutcome> switchTo(String currentTripId, PrepReady prep) async {
    if (await stop(currentTripId) == StopOutcome.failed) {
      return const SwitchStopFailed();
    }
    var waited = Duration.zero;
    while (true) {
      final running = await runningTrip();
      if (running == null || running.config.tripId != currentTripId) {
        if (running != null) {
          // Another trip started meanwhile: never run two.
          return const SwitchOldStillRunning();
        }
        break;
      }
      if (waited >= _stopWait) {
        return const SwitchOldStillRunning();
      }
      await _delay(_poll);
      waited += _poll;
    }
    final outcome = await start(prep);
    return switch (outcome) {
      StartSucceeded(:final tripId) => SwitchStarted(tripId),
      _ => SwitchNewNotStarted(outcome),
    };
  }
}
