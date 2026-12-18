// PRIVACY: never log rows, routes or destinations here (labels, names and
// coordinates, T47 §10).
import 'package:drift/drift.dart';
import 'package:napstop/core/bridge/core_api.g.dart';
import 'package:napstop/core/db/app_database.dart';
import 'package:napstop/core/preferences/trip_settings.dart';
import 'package:napstop/core/trip/domain/favorite_route.dart';
import 'package:napstop/core/trip/domain/trip_destination.dart';
import 'package:napstop/core/trip/domain/trip_record.dart';

/// What [FavoriteRoutesRepository.save] did.
enum FavoriteSaveKind {
  /// A new route at the end.
  inserted,

  /// An existing route was overwritten (same id, or same destination for a
  /// save without id, T47 D10).
  updated,

  /// The edited route took the destination of another route, which was
  /// removed (T47 D10).
  mergedIntoExisting,
}

/// Result of a save. PRIVACY: the id is not personal data.
typedef FavoriteSaveResult = ({String id, FavoriteSaveKind kind});

/// The save would exceed [kMaxFavoriteRoutes] (hard cap). The soft limit of
/// T47 D9 (3 without Pro) is the caller's job.
final class FavoriteLimitException implements Exception {
  const new();

  @override
  String toString() => 'FavoriteLimitException($kMaxFavoriteRoutes)';
}

/// Favorite routes of screen 1 (T47 §7).
abstract interface class FavoriteRoutesRepository {
  /// Ordered by position; emits again after every change.
  Stream<List<FavoriteRoute>> watchAll();

  /// The routes now, ordered by position.
  Future<List<FavoriteRoute>> getAll();

  Future<FavoriteRoute?> byId(String id);

  /// The route with the same `destinationKey`, or null.
  Future<FavoriteRoute?> byDestination(TripDestination d);

  /// [id] null: insert at the end, or overwrite the route with the same
  /// `destinationKey` (D10). [id] set: overwrite that route; when its new
  /// destination is the one of another route, that other route is removed
  /// and this one keeps its id. An icon home/hometown/work used by another
  /// route turns that route into star (D3). More than [kMaxFavoriteRoutes]
  /// → [FavoriteLimitException]. Invalid destination, label or settings, or
  /// an unknown [id] → [ArgumentError]. One transaction.
  Future<FavoriteSaveResult> save(FavoriteRouteInput input, {String? id});

  /// Removes the route, then renumbers the positions.
  Future<void> remove(String id);

  /// Undo of [remove]: back at its old position, the others shift.
  Future<void> restore(FavoriteRoute route);

  /// [idsInOrder] must be a permutation of the current ids, else
  /// [ArgumentError].
  Future<void> reorder(List<String> idsInOrder);

  /// Missing id: no-op.
  Future<void> markUsed(String id, int atMs);
}

final class DriftFavoriteRoutesRepository implements FavoriteRoutesRepository {
  new(this._db, {required this._newId, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final String Function() _newId;
  final DateTime Function() _clock;

  int get _nowMs => _clock().millisecondsSinceEpoch;

  SimpleSelectStatement<$FavoriteRoutesTable, FavoriteRouteRow> _ordered() =>
      _db.select(_db.favoriteRoutes)..orderBy([
        (t) => OrderingTerm.asc(t.position),
        (t) => OrderingTerm.asc(t.createdAt),
      ]);

  @override
  Stream<List<FavoriteRoute>> watchAll() => _ordered().watch().map(
    (rows) => rows.map(_toDomain).toList(growable: false),
  );

  @override
  Future<List<FavoriteRoute>> getAll() => _all();

  Future<List<FavoriteRoute>> _all() async =>
      (await _ordered().get()).map(_toDomain).toList();

  @override
  Future<FavoriteRoute?> byId(String id) async {
    final row = await (_db.select(
      _db.favoriteRoutes,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<FavoriteRoute?> byDestination(TripDestination d) async {
    final key = destinationKey(d);
    for (final r in await _all()) {
      if (destinationKey(r.destination) == key) {
        return r;
      }
    }
    return null;
  }

  @override
  Future<FavoriteSaveResult> save(FavoriteRouteInput input, {String? id}) {
    if (!input.destination.isValid) {
      throw ArgumentError('invalid destination', 'input');
    }
    final label = normalizeFavoriteLabel(input.label);
    final settings = input.settings;
    if (settings != null && !_settingsValid(settings)) {
      throw ArgumentError('invalid settings', 'input');
    }
    return _db.transaction(() async {
      final routes = await _all();
      final key = destinationKey(input.destination);
      final now = _nowMs;
      FavoriteRoute? sameDestination;
      for (final r in routes) {
        if (r.id != id && destinationKey(r.destination) == key) {
          sameDestination = r;
          break;
        }
      }

      final FavoriteRoute? target;
      final FavoriteSaveKind kind;
      if (id == null) {
        target = sameDestination;
        kind = target == null
            ? FavoriteSaveKind.inserted
            : FavoriteSaveKind.updated;
      } else {
        target = routes.where((r) => r.id == id).firstOrNull;
        if (target == null) {
          throw ArgumentError('unknown id', 'id');
        }
        kind = sameDestination == null
            ? FavoriteSaveKind.updated
            : FavoriteSaveKind.mergedIntoExisting;
      }

      if (target == null && routes.length >= kMaxFavoriteRoutes) {
        throw const FavoriteLimitException();
      }
      if (kind == FavoriteSaveKind.mergedIntoExisting) {
        await _delete(sameDestination!.id);
      }
      final savedId = target?.id ?? _newId();
      if (input.icon != FavoriteIcon.star) {
        await (_db.update(_db.favoriteRoutes)..where(
              (t) =>
                  t.icon.equalsValue(input.icon) & t.id.equals(savedId).not(),
            ))
            .write(
              FavoriteRoutesCompanion(
                icon: const Value(FavoriteIcon.star),
                updatedAt: Value(now),
              ),
            );
      }
      final companion = _companion(input, label: label, updatedAtMs: now);
      if (target == null) {
        await _db
            .into(_db.favoriteRoutes)
            .insert(
              companion.copyWith(
                id: Value(savedId),
                // After every other route (renumbered below).
                position: Value(routes.length + 1),
                createdAt: Value(now),
                lastUsedAt: const Value(null),
              ),
            );
      } else {
        await (_db.update(
          _db.favoriteRoutes,
        )..where((t) => t.id.equals(savedId))).write(companion);
      }
      await _renumber();
      return (id: savedId, kind: kind);
    });
  }

  @override
  Future<void> remove(String id) => _db.transaction(() async {
    await _delete(id);
    await _renumber();
  });

  @override
  Future<void> restore(FavoriteRoute route) {
    if (!route.destination.isValid) {
      throw ArgumentError('invalid destination', 'route');
    }
    return _db.transaction(() async {
      final routes = (await _all()).where((r) => r.id != route.id).toList();
      if (routes.length >= kMaxFavoriteRoutes) {
        throw const FavoriteLimitException();
      }
      final at = route.position.clamp(0, routes.length);
      routes.insert(at, route);
      await _delete(route.id);
      // An icon taken meanwhile stays with its new owner (D3).
      final iconTaken =
          route.icon != FavoriteIcon.star &&
          routes.any((r) => r.id != route.id && r.icon == route.icon);
      await _db
          .into(_db.favoriteRoutes)
          .insert(
            _companion(
              route.toInput(),
              label: route.label,
              updatedAtMs: route.updatedAtMs,
            ).copyWith(
              id: Value(route.id),
              position: Value(at),
              icon: iconTaken ? const Value(FavoriteIcon.star) : null,
              createdAt: Value(route.createdAtMs),
              lastUsedAt: Value(route.lastUsedAtMs),
            ),
          );
      for (final (i, r) in routes.indexed) {
        await _setPosition(r.id, i);
      }
    });
  }

  @override
  Future<void> reorder(List<String> idsInOrder) => _db.transaction(() async {
    final current = (await _all()).map((r) => r.id).toSet();
    if (idsInOrder.length != current.length ||
        idsInOrder.toSet().length != idsInOrder.length ||
        !current.containsAll(idsInOrder)) {
      throw ArgumentError('not a permutation of the current ids', 'idsInOrder');
    }
    for (final (i, id) in idsInOrder.indexed) {
      await _setPosition(id, i);
    }
  });

  @override
  Future<void> markUsed(String id, int atMs) =>
      (_db.update(_db.favoriteRoutes)..where((t) => t.id.equals(id))).write(
        FavoriteRoutesCompanion(lastUsedAt: Value(atMs)),
      );

  Future<void> _delete(String id) =>
      (_db.delete(_db.favoriteRoutes)..where((t) => t.id.equals(id))).go();

  Future<void> _setPosition(String id, int position) =>
      (_db.update(_db.favoriteRoutes)..where((t) => t.id.equals(id))).write(
        FavoriteRoutesCompanion(position: Value(position)),
      );

  /// Positions 0..n-1 in the current order.
  Future<void> _renumber() async {
    for (final (i, r) in (await _all()).indexed) {
      if (r.position != i) {
        await _setPosition(r.id, i);
      }
    }
  }

  static bool _settingsValid(TripSettings s) =>
      s.toAlarmChoice().isValid &&
      s.smartTargetMin >= kSmartTargetChipsMin.first &&
      s.smartTargetMin <= kSmartTargetChipsMin.last;

  /// Every column but id, position, created_at and last_used_at.
  static FavoriteRoutesCompanion _companion(
    FavoriteRouteInput input, {
    required String? label,
    required int updatedAtMs,
  }) {
    final d = input.destination;
    final s = input.settings;
    return FavoriteRoutesCompanion(
      label: Value(label),
      icon: Value(input.icon),
      destName: Value(d.name),
      destDetail: Value(d.detail),
      destKind: Value(d.kind),
      destLat: Value(d.lat),
      destLng: Value(d.lng),
      vehicleHint: Value(input.vehicleHint),
      mode: Value(s?.mode),
      distanceThresholdM: Value(s?.distanceThresholdM),
      timeThresholdMin: Value(s?.timeThresholdMin),
      smartTargetMin: Value(s?.smartTargetMin),
      preAlertEnabled: Value(s?.preAlertEnabled),
      alarmStyle: Value(s?.alarmStyle.name),
      dismissMethod: Value(s?.dismissMethod.name),
      updatedAt: Value(updatedAtMs),
    );
  }

  static T? _byName<T extends Enum>(List<T> values, String? name) =>
      name == null ? null : values.asNameMap()[name];

  /// All settings columns set and known, else null (= trip defaults).
  static TripSettings? _settingsOf(FavoriteRouteRow r) {
    final mode = r.mode;
    final distance = r.distanceThresholdM;
    final time = r.timeThresholdMin;
    final smart = r.smartTargetMin;
    final preAlert = r.preAlertEnabled;
    final style = _byName(AlarmStyle.values, r.alarmStyle);
    final dismiss = _byName(DismissMethodMsg.values, r.dismissMethod);
    if (mode == null ||
        distance == null ||
        time == null ||
        smart == null ||
        preAlert == null ||
        style == null ||
        dismiss == null) {
      return null;
    }
    return TripSettings(
      mode: mode,
      distanceThresholdM: distance,
      timeThresholdMin: time,
      preAlertEnabled: preAlert,
      alarmStyle: style,
      dismissMethod: dismiss,
      smartTargetMin: smart,
    );
  }

  static FavoriteRoute _toDomain(FavoriteRouteRow r) => FavoriteRoute(
    id: r.id,
    position: r.position,
    icon: r.icon,
    destination: TripDestination(
      name: r.destName,
      lat: r.destLat,
      lng: r.destLng,
      kind: r.destKind,
      detail: r.destDetail,
    ),
    createdAtMs: r.createdAt,
    updatedAtMs: r.updatedAt,
    label: r.label,
    settings: _settingsOf(r),
    vehicleHint: r.vehicleHint,
    lastUsedAtMs: r.lastUsedAt,
  );
}
