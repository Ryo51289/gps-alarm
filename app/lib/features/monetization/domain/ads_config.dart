/// Remote Config `ads_config` (T42.1 §3.1): where and which ads may show.
/// Pure Dart. The default is [AdsConfig.off] (fail-closed, D1).
///
/// PRIVACY: never log the raw value; [AdsConfig.toString] shows parsed
/// fields only.
library;

import 'package:meta/meta.dart';
import 'package:napstop/core/telemetry/remote_config/strict_json.dart';

// Remote Config key (T29 §6 style): one JSON string. Declared in core (the
// in-app defaults list it) and re-exported here.
export 'package:napstop/core/telemetry/remote_config/remote_config_keys.dart'
    show kAdsConfigKey;

/// Longest accepted value, UTF-16 code units.
const int kAdsConfigMaxChars = 4096;

/// The only schema version this build reads (`"v"`).
const int kAdsConfigVersion = 1;

/// Upper bound of `min_completed_trips`.
const int kAdsConfigMaxMinCompletedTrips = 50;

/// Ad slots; the names are the JSON values.
enum AdSlotId { home, history }

/// House creatives; JSON value of [proUpsell] is `pro_upsell`.
enum HouseCreative {
  proUpsell('pro_upsell');

  new(this.wire);

  final String wire;
}

@immutable
final class AdsConfig {
  const new({
    this.enabled = false,
    this.network = false,
    this.house = true,
    this.minCompletedTrips = 1,
    this.slots = const {AdSlotId.home, AdSlotId.history},
    this.houseCreatives = const [HouseCreative.proUpsell],
  });

  static const AdsConfig off = AdsConfig();

  /// Master switch (fail-closed).
  final bool enabled;

  /// AdMob allowed (T42.3+).
  final bool network;

  /// House banner allowed.
  final bool house;

  /// Q6, range 0..[kAdsConfigMaxMinCompletedTrips].
  final int minCompletedTrips;

  final Set<AdSlotId> slots;

  final List<HouseCreative> houseCreatives;

  @override
  bool operator ==(Object other) =>
      other is AdsConfig &&
      other.enabled == enabled &&
      other.network == network &&
      other.house == house &&
      other.minCompletedTrips == minCompletedTrips &&
      other.slots.length == slots.length &&
      other.slots.containsAll(slots) &&
      _listEquals(other.houseCreatives, houseCreatives);

  @override
  int get hashCode => Object.hash(
    enabled,
    network,
    house,
    minCompletedTrips,
    Object.hashAllUnordered(slots),
    Object.hashAll(houseCreatives),
  );

  @override
  String toString() {
    final slotNames = [
      for (final s in AdSlotId.values)
        if (slots.contains(s)) s.name,
    ];
    final creativeNames = [for (final c in houseCreatives) c.name];
    return 'AdsConfig(enabled: $enabled, network: $network, house: $house, '
        'minCompletedTrips: $minCompletedTrips, slots: $slotNames, '
        'houseCreatives: $creativeNames)';
  }
}

bool _listEquals<T>(List<T> a, List<T> b) {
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

/// Thrown inside [parseAdsConfig] only; never escapes.
final class _Invalid implements Exception {
  const new();
}

const ({AdsConfig config, bool invalid}) _empty = (
  config: AdsConfig.off,
  invalid: false,
);

const ({AdsConfig config, bool invalid}) _invalid = (
  config: AdsConfig.off,
  invalid: true,
);

/// `''` → (AdsConfig.off, invalid: false). Anything unusable →
/// (AdsConfig.off, invalid: true). Rules: T42.1 §3.1 table. Uses the engine
/// JSON grammar ([parseStrictJson]); unknown keys and unknown slot/creative
/// names are ignored (forward compatible); missing keys take the defaults.
({AdsConfig config, bool invalid}) parseAdsConfig(String raw) {
  if (raw.isEmpty) {
    return _empty;
  }
  if (raw.length > kAdsConfigMaxChars) {
    return _invalid;
  }
  final Object? root;
  try {
    root = parseStrictJson(raw);
  } on FormatException {
    return _invalid;
  }
  if (root is! Map<String, Object?>) {
    return _invalid;
  }
  try {
    final v = root['v'];
    if (v is! JsonNumberLexeme || v.asDouble() != kAdsConfigVersion) {
      return _invalid;
    }
    const d = AdsConfig.off;
    return (
      config: AdsConfig(
        enabled: _bool(root, 'enabled', d.enabled),
        network: _bool(root, 'network', d.network),
        house: _bool(root, 'house', d.house),
        minCompletedTrips: _minTrips(root, d.minCompletedTrips),
        slots: root.containsKey('slots')
            ? _names(root['slots'], AdSlotId.values, (s) => s.name).toSet()
            : d.slots,
        houseCreatives: root.containsKey('house_creatives')
            ? _names(
                root['house_creatives'],
                HouseCreative.values,
                (c) => c.wire,
              )
            : d.houseCreatives,
      ),
      invalid: false,
    );
  } on _Invalid {
    return _invalid;
  }
}

bool _bool(Map<String, Object?> root, String key, bool fallback) {
  if (!root.containsKey(key)) {
    return fallback;
  }
  final value = root[key];
  if (value is! bool) {
    throw const _Invalid();
  }
  return value;
}

int _minTrips(Map<String, Object?> root, int fallback) {
  const key = 'min_completed_trips';
  if (!root.containsKey(key)) {
    return fallback;
  }
  final value = root[key];
  if (value is! JsonNumberLexeme) {
    throw const _Invalid();
  }
  final lexeme = value.lexeme;
  if (lexeme.contains('.') || lexeme.contains('e') || lexeme.contains('E')) {
    throw const _Invalid();
  }
  final n = int.tryParse(lexeme);
  if (n == null || n < 0 || n > kAdsConfigMaxMinCompletedTrips) {
    throw const _Invalid();
  }
  return n;
}

/// A JSON array of strings → the known values in array order, without
/// duplicates; unknown names are skipped.
List<T> _names<T>(Object? value, List<T> all, String Function(T) wireOf) {
  if (value is! List<Object?>) {
    throw const _Invalid();
  }
  final byWire = {for (final t in all) wireOf(t): t};
  final out = <T>[];
  for (final item in value) {
    if (item is! String) {
      throw const _Invalid();
    }
    final t = byWire[item];
    if (t != null && !out.contains(t)) {
      out.add(t);
    }
  }
  return out;
}
