/// The switch flow of screen 1 (T47 §3.4): which sheet to show after each
/// step of [FavoriteSwitch]. The screen implements [FavoriteFlowUi]; the
/// pending operation lives here, not in the widget, so a rebuild keeps it.
///
/// PRIVACY: nothing here logs.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:napstop/core/trip/domain/favorite_route.dart';
import 'package:napstop/core/trip/trip_providers.dart';
import 'package:napstop/features/alarm_settings/domain/trip_starter.dart';
import 'package:napstop/features/favorites/data/favorite_providers.dart';
import 'package:napstop/features/favorites/domain/favorite_logic.dart';
import 'package:napstop/features/favorites/domain/favorite_switch.dart';
import 'package:napstop/features/onboarding/domain/start_check.dart';

/// What the flow asks of the screen. Every method is called only while
/// [mounted].
abstract interface class FavoriteFlowUi {
  bool get mounted;

  /// Screen 4 (`go`).
  void openTracking();

  /// `StopConfirmSheet` (T26 D14); true = stop.
  Future<bool> confirmStop(String destinationName);

  /// "Kiểm tra trước khi ngủ"; true = "Vẫn bắt đầu".
  Future<bool> confirmWarnings(List<QuickStartWarning> warnings);

  /// "Đổi sang tuyến …?" (with the warnings); true = "Đổi tuyến".
  Future<bool> confirmSwitch({
    required FavoriteRoute target,
    required String currentName,
    required List<QuickStartWarning> warnings,
  });

  /// `StartBlockedSheet`; true = "Cấp quyền".
  Future<bool> showBlocked(List<StartRequirement> missing);

  /// Screen 0; completes when the user is back.
  Future<void> openOnboarding();

  /// Snack bar with the screen 3 text of [error]; [retry] adds "Thử lại".
  void showStartError(StartError error, {VoidCallback? retry});

  /// `favStopFailed`; [retry] adds "Thử lại".
  void showStopFailed({VoidCallback? retry});

  /// Live announcement after a start ([startedRoute] non-null) or a stop.
  void announce({FavoriteRoute? startedRoute});
}

/// Why a switch left no trip for the new route (T47 §9, R4).
enum SwitchFailureKind {
  /// The old trip stopped, the new route did not start.
  newNotStarted,

  /// `stopTrip` was sent but the old trip did not end within 5 s; the new
  /// route did not start (orchestrator, review T47.1 #3a).
  oldStillRunning,
}

/// The red banner of screen 1 after a failed switch.
///
/// PRIVACY: [toString] prints no name.
@immutable
final class SwitchFailureInfo {
  const new(this.routeId, this.kind, this.stoppedTripId);

  final String routeId;
  final SwitchFailureKind kind;

  /// The old trip the switch stopped.
  final String stoppedTripId;

  @override
  bool operator ==(Object other) =>
      other is SwitchFailureInfo &&
      other.routeId == routeId &&
      other.kind == kind &&
      other.stoppedTripId == stoppedTripId;

  @override
  int get hashCode => Object.hash(routeId, kind, stoppedTripId);

  @override
  String toString() => 'SwitchFailureInfo(${kind.name})';
}

/// The banner of a failed switch. It stays (also during "Thử lại") until a
/// trip other than the stopped one runs (review T47.1 #3b); a new failure
/// replaces it.
final switchFailureProvider =
    NotifierProvider<SwitchFailure, SwitchFailureInfo?>(SwitchFailure.new);

final class SwitchFailure extends Notifier<SwitchFailureInfo?> {
  @override
  SwitchFailureInfo? build() {
    // A provider listener (not one in the widget): it pauses with screen 1
    // like the other listeners of activeTripProvider (T42.1 minor #1).
    ref.listen(activeTripProvider, (_, next) {
      final trip = next.value;
      final failure = state;
      if (trip != null &&
          failure != null &&
          trip.tripId != failure.stoppedTripId) {
        state = null;
      }
    });
    return null;
  }

  // A setter would read as a field write from the screen.
  // ignore: use_setters_to_change_properties
  void set(SwitchFailureInfo? failure) => state = failure;
}

/// The pending start/stop (T47 §3.4), plus the flow.
final favoriteSwitchControllerProvider =
    NotifierProvider<FavoriteSwitchController, FavoritePending?>(
      FavoriteSwitchController.new,
    );

final class FavoriteSwitchController extends Notifier<FavoritePending?> {
  @override
  FavoritePending? build() => null;

  FavoriteSwitch get _switch => ref.read(favoriteSwitchProvider);

  void _set(FavoritePending? pending) {
    if (ref.mounted) {
      state = pending;
    }
  }

  /// A tap on the row (or switch) of route [id].
  Future<void> tap(String id, FavoriteFlowUi ui) async {
    final view = ref.read(favoritesViewProvider);
    final route = view.routeById(id);
    if (route == null) {
      return;
    }
    final plan = planSwitchTap(
      id: id,
      stateKnown: view.stateKnown,
      active: view.active,
      activeFavoriteId: view.activeFavoriteId,
      pendingId: state?.id,
    );
    switch (plan) {
      case PlanIgnore():
        return;
      case PlanOpenTracking():
        ui.openTracking();
      case PlanConfirmStop(:final tripId):
        if (await ui.confirmStop(view.active!.destinationName) && ui.mounted) {
          await _stop(route, tripId, ui);
        }
      case PlanStart():
        await _attempt(route, ui, canRetry: true);
      case PlanConfirmSwitch(:final currentTripId, :final currentName):
        await _attempt(
          route,
          ui,
          canRetry: true,
          current: (tripId: currentTripId, name: currentName),
        );
    }
  }

  Future<void> _stop(
    FavoriteRoute route,
    String tripId,
    FavoriteFlowUi ui,
  ) async {
    _set(FavoritePending(route.id, FavoritePendingKind.stopping));
    final outcome = await _switch.stop(tripId);
    _set(null);
    if (!ui.mounted) {
      return;
    }
    switch (outcome) {
      case StopOutcome.stopped:
        ui.announce();
      case StopOutcome.failed:
        ui.showStopFailed(retry: () => unawaited(_stop(route, tripId, ui)));
    }
  }

  /// A start of [route]; with [current] a switch from that trip (D7).
  /// [canRetry]: after "Cấp quyền" and screen 0, try once more (D4).
  Future<void> _attempt(
    FavoriteRoute route,
    FavoriteFlowUi ui, {
    required bool canRetry,
    ({String tripId, String name})? current,
  }) async {
    _set(FavoritePending(route.id, FavoritePendingKind.starting));
    final prep = await _switch.prepare(route);
    _set(null);
    if (!ui.mounted) {
      return;
    }
    switch (prep) {
      case PrepBlocked(:final missing):
        await _blocked(
          route,
          missing,
          ui,
          canRetry: canRetry,
          current: current,
        );
      case PrepFailed(:final error):
        ui.showStartError(error);
      case final PrepReady ready:
        if (current == null) {
          await _start(route, ready, ui, canRetry: canRetry);
        } else {
          await _switchTo(route, ready, ui, current);
        }
    }
  }

  Future<void> _blocked(
    FavoriteRoute route,
    List<StartRequirement> missing,
    FavoriteFlowUi ui, {
    required bool canRetry,
    ({String tripId, String name})? current,
  }) async {
    // After one retry a block shows nothing (no loop, T47 §3.4).
    if (!canRetry || !await ui.showBlocked(missing) || !ui.mounted) {
      return;
    }
    await ui.openOnboarding();
    if (!ui.mounted) {
      return;
    }
    await _attempt(route, ui, canRetry: false, current: current);
  }

  Future<void> _start(
    FavoriteRoute route,
    PrepReady prep,
    FavoriteFlowUi ui, {
    required bool canRetry,
  }) async {
    if (prep.warnings.isNotEmpty &&
        (!await ui.confirmWarnings(prep.warnings) || !ui.mounted)) {
      return;
    }
    _set(FavoritePending(route.id, FavoritePendingKind.starting));
    final outcome = await _switch.start(prep);
    if (outcome case StartFailed(error: StartError.tripActive)) {
      // A trip runs that screen 1 did not know of yet: offer the switch.
      final running = await _switch.runningTrip();
      _set(null);
      if (!ui.mounted) {
        return;
      }
      if (running == null) {
        ui.showStartError(StartError.tripActive);
        return;
      }
      await _switchTo(route, prep, ui, (
        tripId: running.config.tripId,
        name: running.config.destinationName,
      ));
      return;
    }
    _set(null);
    if (!ui.mounted) {
      return;
    }
    switch (outcome) {
      case StartSucceeded():
        ui
          ..announce(startedRoute: route)
          ..openTracking();
      case StartBlocked(:final missing):
        await _blocked(route, missing, ui, canRetry: canRetry);
      case StartFailed(:final error):
        ui.showStartError(
          error,
          retry: error == StartError.generic || error == StartError.timeout
              ? () => unawaited(_attempt(route, ui, canRetry: canRetry))
              : null,
        );
    }
  }

  Future<void> _switchTo(
    FavoriteRoute route,
    PrepReady prep,
    FavoriteFlowUi ui,
    ({String tripId, String name}) current,
  ) async {
    final confirmed = await ui.confirmSwitch(
      target: route,
      currentName: current.name,
      warnings: prep.warnings,
    );
    if (!confirmed || !ui.mounted) {
      return;
    }
    _set(FavoritePending(route.id, FavoritePendingKind.starting));
    final outcome = await _switch.switchTo(current.tripId, prep);
    _set(null);
    final failure = switch (outcome) {
      SwitchNewNotStarted() => SwitchFailureKind.newNotStarted,
      SwitchOldStillRunning() => SwitchFailureKind.oldStillRunning,
      _ => null,
    };
    if (failure != null && ref.mounted) {
      // Shown also when the user comes back to screen 1.
      ref
          .read(switchFailureProvider.notifier)
          .set(SwitchFailureInfo(route.id, failure, current.tripId));
    }
    if (!ui.mounted) {
      return;
    }
    switch (outcome) {
      case SwitchStarted():
        ui
          ..announce(startedRoute: route)
          ..openTracking();
      case SwitchStopFailed():
        ui.showStopFailed();
      case SwitchOldStillRunning():
      case SwitchNewNotStarted():
        // The banner (above).
        break;
    }
  }
}
