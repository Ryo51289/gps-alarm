/// Favorite routes of screen 1 (T47 §3.1): a destination plus the full alarm
/// settings, started with one switch.
library;

import 'package:meta/meta.dart';
import 'package:napstop/core/bridge/core_api.g.dart';
import 'package:napstop/core/preferences/trip_settings.dart';
import 'package:napstop/core/trip/domain/trip_destination.dart';

/// Icon of a favorite route. home/hometown/work: at most one route each
/// (T47 D3); star ("Khác"): any number. Stored by these wire names.
enum FavoriteIcon { home, hometown, work, star }

/// Free: 3, Pro: 10 (T47 D9). 10 is also the hard cap of the repository.
const int kFreeFavoriteRoutes = 3;
const int kMaxFavoriteRoutes = 10;

/// Longest user label, UTF-16 code units, after trim.
const int kMaxFavoriteLabelLength = 40;

/// A saved route.
///
/// PRIVACY: [toString] never prints the label, the name or the coordinates.
@immutable
final class FavoriteRoute {
  const new({
    required this.id,
    required this.position,
    required this.icon,
    required this.destination,
    required this.createdAtMs,
    required this.updatedAtMs,
    this.label,
    this.settings,
    this._vehicleHint,
    this.lastUsedAtMs,
  });

  /// UUID v4 (`newTripId` format), or `slot-home` | `slot-hometown` |
  /// `slot-work` for rows migrated from the v1 saved places.
  final String id;

  /// 0-based, dense after every write.
  final int position;
  final FavoriteIcon icon;
  final TripDestination destination;

  /// Null: the default label (Nhà/Quê/Công ty, or the destination name).
  final String? label;

  /// Null: the trip defaults at start time (T47 D1).
  final TripSettings? settings;
  final VehicleKindMsg? _vehicleHint;
  final int createdAtMs;
  final int updatedAtMs;

  /// Set by a successful switch start (statistics only, not ordering).
  final int? lastUsedAtMs;

  /// Sent as `TripConfigMsg.vehicleHint`.
  VehicleKindMsg get vehicleHint =>
      _vehicleHint ?? vehicleHintFor(destination.kind);

  /// The stored hint, null when it follows the destination kind.
  VehicleKindMsg? get storedVehicleHint => _vehicleHint;

  /// What a save of this route would write (edit keeps everything).
  FavoriteRouteInput toInput() => FavoriteRouteInput(
    icon: icon,
    destination: destination,
    label: label,
    settings: settings,
    vehicleHint: _vehicleHint,
  );

  /// A copy with the given fields replaced. Nullable fields cannot be reset
  /// to null here.
  FavoriteRoute copyWith({
    int? position,
    FavoriteIcon? icon,
    TripDestination? destination,
    String? label,
    TripSettings? settings,
    VehicleKindMsg? vehicleHint,
    int? updatedAtMs,
    int? lastUsedAtMs,
  }) => FavoriteRoute(
    id: id,
    position: position ?? this.position,
    icon: icon ?? this.icon,
    destination: destination ?? this.destination,
    createdAtMs: createdAtMs,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    label: label ?? this.label,
    settings: settings ?? this.settings,
    vehicleHint: vehicleHint ?? _vehicleHint,
    lastUsedAtMs: lastUsedAtMs ?? this.lastUsedAtMs,
  );

  @override
  bool operator ==(Object other) =>
      other is FavoriteRoute &&
      other.id == id &&
      other.position == position &&
      other.icon == icon &&
      other.destination == destination &&
      other.label == label &&
      other.settings == settings &&
      other._vehicleHint == _vehicleHint &&
      other.createdAtMs == createdAtMs &&
      other.updatedAtMs == updatedAtMs &&
      other.lastUsedAtMs == lastUsedAtMs;

  @override
  int get hashCode => Object.hash(
    id,
    position,
    icon,
    destination,
    label,
    settings,
    _vehicleHint,
    createdAtMs,
    updatedAtMs,
    lastUsedAtMs,
  );

  @override
  String toString() =>
      'FavoriteRoute(${icon.name}, ${settings == null ? 'defaults' : 'own'})';
}

/// What a save writes (no id, position or timestamps).
///
/// PRIVACY: [toString] never prints the label, the name or the coordinates.
@immutable
final class FavoriteRouteInput {
  const new({
    required this.icon,
    required this.destination,
    this.label,
    this.settings,
    this.vehicleHint,
  });

  final FavoriteIcon icon;
  final TripDestination destination;
  final String? label;
  final TripSettings? settings;

  /// Null: follows the destination kind.
  final VehicleKindMsg? vehicleHint;

  @override
  bool operator ==(Object other) =>
      other is FavoriteRouteInput &&
      other.icon == icon &&
      other.destination == destination &&
      other.label == label &&
      other.settings == settings &&
      other.vehicleHint == vehicleHint;

  @override
  int get hashCode =>
      Object.hash(icon, destination, label, settings, vehicleHint);

  @override
  String toString() =>
      'FavoriteRouteInput(${icon.name}, '
      '${settings == null ? 'defaults' : 'own'})';
}

/// Null when [raw] is null; else trimmed. Blank, or longer than
/// [kMaxFavoriteLabelLength] UTF-16 code units: [ArgumentError] (the value
/// is never quoted).
String? normalizeFavoriteLabel(String? raw) {
  if (raw == null) {
    return null;
  }
  final t = raw.trim();
  if (t.isEmpty) {
    throw ArgumentError('blank label', 'label');
  }
  if (t.length > kMaxFavoriteLabelLength) {
    throw ArgumentError('label too long', 'label');
  }
  return t;
}
