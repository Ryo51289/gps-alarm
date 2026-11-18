/// The per-trip Smart mode minutes sent to the engine (T46 §3).
library;

import 'package:napstop/core/bridge/core_api.g.dart';
import 'package:napstop/core/preferences/trip_settings.dart';
import 'package:napstop/core/telemetry/remote_config/engine_params_override.dart';
import 'package:napstop/core/telemetry/remote_config/strict_json.dart';
import 'package:napstop/core/text/kotlin_blank.dart';

/// `TripConfigMsg.engineParamsJson` of a trip (T46 D2, D3).
///
/// [overrideJson] is the Remote Config value as read once by screen 3
/// (`EngineParamsOverride.json`: null, or a strict-JSON object of at most
/// [kEngineParamsMaxChars] UTF-16 units).
/// - mode distance/time → [overrideJson] verbatim (byte-identical to pre-T46).
/// - mode smart → [overrideJson] with `"smartTargetS":<smartTargetMin*60>`
///   appended as the LAST member, so it wins over a duplicate key in all three
///   parsers (Dart strict_json, Kotlin/Swift MiniJson: T12 C12). The Remote
///   Config part is kept byte for byte (never re-encoded). If the merged
///   string is too long, or [overrideJson] is not a JSON object, only
///   `{"smartTargetS":N}` is sent.
///
/// Never throws, never logs.
String? engineParamsJsonForTrip({
  required AlarmModeMsg mode,
  required int smartTargetMin,
  required String? overrideJson,
}) {
  if (mode != AlarmModeMsg.smart) {
    return overrideJson;
  }
  final seconds = normalizeSmartTargetMin(smartTargetMin) * 60;
  final entry = '"smartTargetS":$seconds';
  final alone = '{$entry}';
  if (overrideJson == null || isBlankLikeKotlin(overrideJson)) {
    return alone;
  }
  final Object? tree;
  try {
    tree = parseStrictJson(overrideJson);
  } on FormatException {
    return alone;
  }
  if (tree is! Map<String, Object?> || tree.isEmpty) {
    return alone;
  }
  final t = _trimRightJsonWs(overrideJson);
  final merged = '${t.substring(0, t.length - 1)},$entry}';
  if (merged.length > kEngineParamsMaxChars) {
    return alone;
  }
  return merged;
}

/// [s] without trailing RFC 8259 whitespace (space, tab, LF, CR).
String _trimRightJsonWs(String s) {
  var end = s.length;
  while (end > 0) {
    final c = s.codeUnitAt(end - 1);
    if (c != 0x20 && c != 0x09 && c != 0x0A && c != 0x0D) {
      break;
    }
    end--;
  }
  return s.substring(0, end);
}
