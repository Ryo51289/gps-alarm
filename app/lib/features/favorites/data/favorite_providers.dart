/// Providers of the favorite routes (T47 §7).
///
/// PRIVACY: errors are reported by type only; nothing here logs routes.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:napstop/app/clock.dart';
import 'package:napstop/core/bridge/core_bridge_provider.dart';
import 'package:napstop/core/diagnostics/report_error.dart';
import 'package:napstop/core/preferences/preferences_repository.dart';
import 'package:napstop/core/telemetry/remote_config/engine_params_providers.dart';
import 'package:napstop/core/trip/domain/favorite_route.dart';
import 'package:napstop/core/trip/domain/trip_record.dart';
import 'package:napstop/core/trip/trip_providers.dart';
import 'package:napstop/features/alarm_settings/data/alarm_settings_providers.dart';
import 'package:napstop/features/favorites/domain/favorite_logic.dart';
import 'package:napstop/features/favorites/domain/favorite_switch.dart';
import 'package:napstop/features/monetization/domain/ad_decision.dart';
import 'package:napstop/features/monetization/domain/pro_feature.dart';
import 'package:napstop/features/monetization/presentation/monetization_providers.dart';

/// The routes, ordered by position.
final favoriteRoutesProvider = StreamProvider<List<FavoriteRoute>>(
  (ref) => ref.watch(favoriteRoutesRepositoryProvider).watchAll(),
);

/// The history row of the running trip, read once per trip id (T47 D8).
/// Null when no trip runs. A read error counts as "no row".
final FutureProvider<ActiveTripRecord?> activeTripRecordProvider =
    FutureProvider<ActiveTripRecord?>((ref) async {
      final tripId = await ref.watch(
        activeTripProvider.selectAsync((a) => a?.tripId),
      );
      if (tripId == null) {
        return null;
      }
      try {
        final record = await ref.watch(tripsRepositoryProvider).byId(tripId);
        return ActiveTripRecord(tripId, record);
      } on Object catch (error, stack) {
        reportNonFatal('activeTripRecordProvider', error, stack);
        return ActiveTripRecord(tripId, null);
      }
    });

/// [record] of trip [tripId]; null when the row is missing or unreadable.
@immutable
final class ActiveTripRecord {
  const new(this.tripId, this.record);

  final String tripId;
  final TripRecord? record;

  @override
  bool operator ==(Object other) =>
      other is ActiveTripRecord &&
      other.tripId == tripId &&
      other.record == record;

  @override
  int get hashCode => Object.hash(tripId, record);

  @override
  String toString() => 'ActiveTripRecord(${record != null})';
}

/// What the favorite section of screen 1 needs.
///
/// PRIVACY: [toString] never prints names.
@immutable
final class FavoritesView {
  const new({
    required this.routes,
    required this.loadError,
    required this.active,
    required this.stateKnown,
    required this.activeFavoriteId,
  });

  /// Null while loading or on a database error.
  final List<FavoriteRoute>? routes;
  final bool loadError;

  /// The running trip (an error of [activeTripProvider] = no trip, T22).
  final ActiveTripSummary? active;

  /// The routes, the running trip and its history row are read.
  final bool stateKnown;
  final String? activeFavoriteId;

  FavoriteRoute? routeById(String id) =>
      routes?.where((r) => r.id == id).firstOrNull;

  @override
  bool operator ==(Object other) =>
      other is FavoritesView &&
      _sameList(other.routes, routes) &&
      other.loadError == loadError &&
      other.active == active &&
      other.stateKnown == stateKnown &&
      other.activeFavoriteId == activeFavoriteId;

  static bool _sameList(List<FavoriteRoute>? a, List<FavoriteRoute>? b) {
    if (a == null || b == null) {
      return a == b;
    }
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    routes == null ? null : Object.hashAll(routes!),
    loadError,
    active,
    stateKnown,
    activeFavoriteId,
  );

  @override
  String toString() =>
      'FavoritesView(${routes?.length}, $loadError, $stateKnown, '
      '${activeFavoriteId != null})';
}

/// T47 D8 + §2: routes, running trip, active route, loading state.
final favoritesViewProvider = Provider<FavoritesView>((ref) {
  final routesAsync = ref.watch(favoriteRoutesProvider);
  final tripAsync = ref.watch(activeTripProvider);
  final recordAsync = ref.watch(activeTripRecordProvider);
  final routes = routesAsync.hasError ? null : routesAsync.value;
  final tripKnown = tripAsync.hasValue || tripAsync.hasError;
  final active = tripAsync.hasError ? null : tripAsync.value;
  final record = recordAsync.value;
  // The row must belong to the trip shown now (no stale row of the
  // previous trip while the new one is read).
  final recordKnown =
      active == null || (record != null && record.tripId == active.tripId);
  return FavoritesView(
    routes: routes,
    loadError: routesAsync.hasError,
    active: active,
    stateKnown: routes != null && tripKnown && recordKnown,
    activeFavoriteId: active == null || routes == null
        ? null
        : activeFavoriteId(routes, record?.record),
  );
});

/// T47 D9: Pro unlocks up to [kMaxFavoriteRoutes] routes. With the gates
/// off (now) everyone has 10; the entitlement is only read when they are on.
final favoriteLimitProvider = Provider<int>((ref) {
  final status = kProGatesEnforced
      ? ref.watch(entitlementProvider).status
      : ProStatus.unknown;
  return favoriteLimit(
    proUnlocked: isProFeatureUnlocked(
      ProFeature.unlimitedSavedPlaces,
      status: status,
    ),
  );
});

final favoriteSwitchProvider = Provider<FavoriteSwitch>((ref) {
  final clock = ref.watch(clockProvider);
  return FavoriteSwitch(
    bridge: ref.watch(coreBridgeProvider),
    starter: ref.watch(tripStarterProvider),
    prefs: ref.watch(preferencesRepositoryProvider),
    params: ref.watch(engineParamsReaderProvider),
    routes: ref.watch(favoriteRoutesRepositoryProvider),
    nowMs: () => clock().millisecondsSinceEpoch,
  );
});
