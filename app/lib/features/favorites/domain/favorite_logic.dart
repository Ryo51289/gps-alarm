/// Pure rules of the favorite route switch of screen 1 (T47 §3.2).
///
/// PRIVACY: no toString here prints a label, a name or coordinates.
library;

import 'package:meta/meta.dart';
import 'package:napstop/core/bridge/core_api.g.dart';
import 'package:napstop/core/preferences/trip_settings.dart';
import 'package:napstop/core/trip/domain/favorite_route.dart';
import 'package:napstop/core/trip/domain/trip_destination.dart';
import 'package:napstop/core/trip/domain/trip_draft.dart';
import 'package:napstop/core/trip/domain/trip_record.dart';
import 'package:napstop/core/trip/trip_providers.dart' show ActiveTripSummary;
import 'package:napstop/features/alarm_settings/domain/alarm_settings_hints.dart';
import 'package:napstop/features/alarm_settings/domain/alarm_settings_params.dart';

export 'package:napstop/core/trip/domain/favorite_route.dart'
    show normalizeFavoriteLabel;
export 'package:napstop/core/trip/domain/trip_record.dart' show destinationKey;

/// T47 D9: free 3, Pro 10.
int favoriteLimit({required bool proUnlocked}) =>
    proUnlocked ? kMaxFavoriteRoutes : kFreeFavoriteRoutes;

/// A new route may be added when [count] is below the limit. Routes above
/// the limit (gate turned on later) stay usable (D9).
bool canAddFavorite(int count, {required bool proUnlocked}) =>
    count < favoriteLimit(proUnlocked: proUnlocked);

/// T47 D1: the settings a start uses.
TripSettings settingsForStart(FavoriteRoute f, TripSettings defaults) =>
    (f.settings ?? defaults).normalized();

/// The draft of a start from [f]: [DestinationSource.favoriteSwitch] for the
/// switch, [DestinationSource.favorite] for screen 3 via the sheet.
TripDraft draftOf(FavoriteRoute f, DestinationSource source) => TripDraft(
  destination: f.destination,
  source: source,
  vehicleHint: f.vehicleHint,
);

/// The icon a new route gets: the first free of home/hometown/work, else
/// star (T47 §4 "Thêm tuyến").
FavoriteIcon firstFreeIcon(List<FavoriteRoute> routes) {
  final used = routes.map((r) => r.icon).toSet();
  for (final icon in const [
    FavoriteIcon.home,
    FavoriteIcon.hometown,
    FavoriteIcon.work,
  ]) {
    if (!used.contains(icon)) {
      return icon;
    }
  }
  return FavoriteIcon.star;
}

/// T47 D8: the route whose destination is the one of the running trip's
/// history row. Null when [activeRecord] is null or simulated, or no route
/// matches.
String? activeFavoriteId(List<FavoriteRoute> routes, TripRecord? activeRecord) {
  if (activeRecord == null || activeRecord.simulated) {
    return null;
  }
  final key = destinationKey(activeRecord.destination);
  for (final r in routes) {
    if (destinationKey(r.destination) == key) {
      return r.id;
    }
  }
  return null;
}

/// A non-blocking warning shown before a switch start (T47 D4).
@immutable
sealed class QuickStartWarning {
  const new();
}

/// Battery at or below `lowBatteryAlarmPct` and not charging.
final class LowBatteryWarning extends QuickStartWarning {
  const new(this.pct);

  final int pct;

  @override
  bool operator ==(Object other) =>
      other is LowBatteryWarning && other.pct == pct;

  @override
  int get hashCode => pct.hashCode;

  @override
  String toString() => 'LowBatteryWarning($pct)';
}

/// Alarm stream muted or Do Not Disturb blocks alarms.
final class AlarmSilencedWarning extends QuickStartWarning {
  const new();

  @override
  bool operator ==(Object other) => other is AlarmSilencedWarning;

  @override
  int get hashCode => (AlarmSilencedWarning).hashCode;

  @override
  String toString() => 'AlarmSilencedWarning()';
}

/// The warnings of screen 3's banners, in this order. Unknown status: none.
List<QuickStartWarning> quickStartWarnings(
  DeviceStatusMsg? status,
  AlarmSettingsParams p,
) {
  final pct = lowBatteryWarningPct(status, p);
  return [
    if (pct != null) LowBatteryWarning(pct),
    if (alarmMayBeSilenced(status)) const AlarmSilencedWarning(),
  ];
}

/// What a tap on a route's switch does (T47 D4–D7).
@immutable
sealed class SwitchTapPlan {
  const new();
}

/// State unknown (loading) or an operation is pending.
final class PlanIgnore extends SwitchTapPlan {
  const new();

  @override
  String toString() => 'PlanIgnore()';
}

/// No trip running.
final class PlanStart extends SwitchTapPlan {
  const new();

  @override
  String toString() => 'PlanStart()';
}

/// This route is on and the trip is acquiring/tracking.
final class PlanConfirmStop extends SwitchTapPlan {
  const new(this.tripId);

  final String tripId;

  @override
  bool operator ==(Object other) =>
      other is PlanConfirmStop && other.tripId == tripId;

  @override
  int get hashCode => tripId.hashCode;

  @override
  String toString() => 'PlanConfirmStop()';
}

/// This route is on and the trip is alarming/snoozed/overshot: screen 4.
final class PlanOpenTracking extends SwitchTapPlan {
  const new();

  @override
  String toString() => 'PlanOpenTracking()';
}

/// Another trip runs (any source, simulated included).
final class PlanConfirmSwitch extends SwitchTapPlan {
  const new({required this.currentTripId, required this.currentName});

  final String currentTripId;
  final String currentName;

  @override
  bool operator ==(Object other) =>
      other is PlanConfirmSwitch &&
      other.currentTripId == currentTripId &&
      other.currentName == currentName;

  @override
  int get hashCode => Object.hash(currentTripId, currentName);

  @override
  String toString() => 'PlanConfirmSwitch()';
}

/// Phases in which a tap on the active route opens screen 4 instead of
/// stopping (T47 D6).
const Set<TripPhaseMsg> kRingingPhases = {
  TripPhaseMsg.alarming,
  TripPhaseMsg.snoozed,
  TripPhaseMsg.overshot,
};

/// T47 §3.2. [stateKnown]: the running trip, its history row and the routes
/// are read.
SwitchTapPlan planSwitchTap({
  required String id,
  required bool stateKnown,
  required ActiveTripSummary? active,
  required String? activeFavoriteId,
  required String? pendingId,
}) {
  if (!stateKnown || pendingId != null) {
    return const PlanIgnore();
  }
  if (active == null) {
    return const PlanStart();
  }
  if (activeFavoriteId == id) {
    return kRingingPhases.contains(active.phase)
        ? const PlanOpenTracking()
        : PlanConfirmStop(active.tripId);
  }
  return PlanConfirmSwitch(
    currentTripId: active.tripId,
    currentName: active.destinationName,
  );
}

enum FavoritePendingKind { starting, stopping }

/// A start or stop in progress on route [id] (memory only, T47 §3.4).
@immutable
final class FavoritePending {
  const new(this.id, this.kind);

  final String id;
  final FavoritePendingKind kind;

  @override
  bool operator ==(Object other) =>
      other is FavoritePending && other.id == id && other.kind == kind;

  @override
  int get hashCode => Object.hash(id, kind);

  @override
  String toString() => 'FavoritePending(${kind.name})';
}

/// What one row shows (T47 §2).
enum FavoriteSwitchState { off, on, starting, stopping, disabled, loading }

/// Per-row state for [routes]: `loading` while the state is unknown; with a
/// pending operation its row shows it and every other row is `disabled`.
Map<String, FavoriteSwitchState> switchStates({
  required List<FavoriteRoute> routes,
  required bool stateKnown,
  required String? activeFavoriteId,
  required FavoritePending? pending,
}) => {
  for (final r in routes)
    r.id: switch (pending) {
      _ when !stateKnown => FavoriteSwitchState.loading,
      FavoritePending(:final id, kind: FavoritePendingKind.starting)
          when id == r.id =>
        FavoriteSwitchState.starting,
      FavoritePending(:final id, kind: FavoritePendingKind.stopping)
          when id == r.id =>
        FavoriteSwitchState.stopping,
      FavoritePending() => FavoriteSwitchState.disabled,
      null when r.id == activeFavoriteId => FavoriteSwitchState.on,
      null => FavoriteSwitchState.off,
    },
};

/// What screen 2's "Lưu" sheet writes for [destination] picked into [icon]
/// (star = "Tuyến khác", T47 §4):
/// - a route already has this destination (D10): that route, taking [icon]
///   unless star;
/// - [icon] is home/hometown/work and used: that route gets the new
///   destination, keeps its label and settings (the hint follows the kind);
/// - else a new route with the trip defaults.
({FavoriteRouteInput input, String? id}) saveFromPicker(
  List<FavoriteRoute> routes,
  FavoriteIcon icon,
  TripDestination destination,
) {
  final key = destinationKey(destination);
  final same = routes.where((r) => destinationKey(r.destination) == key);
  if (same.isNotEmpty) {
    final r = same.first;
    return (
      input: FavoriteRouteInput(
        icon: icon == FavoriteIcon.star ? r.icon : icon,
        destination: r.destination,
        label: r.label,
        settings: r.settings,
        vehicleHint: r.storedVehicleHint,
      ),
      id: r.id,
    );
  }
  final slot = icon == FavoriteIcon.star
      ? null
      : routes.where((r) => r.icon == icon).firstOrNull;
  if (slot != null) {
    return (
      input: FavoriteRouteInput(
        icon: slot.icon,
        destination: destination,
        label: slot.label,
        settings: slot.settings,
      ),
      id: slot.id,
    );
  }
  return (
    input: FavoriteRouteInput(icon: icon, destination: destination),
    id: null,
  );
}

/// The edited [route] with [destination] instead (T47.1 "Sửa tuyến": a new
/// destination, same name, icon and settings; the hint follows the kind).
FavoriteRouteInput withDestination(
  FavoriteRoute route,
  TripDestination destination,
) => FavoriteRouteInput(
  icon: route.icon,
  destination: destination,
  label: route.label,
  settings: route.settings,
);
