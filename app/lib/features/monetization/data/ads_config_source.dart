/// The active `ads_config` (T42.1 §4): Remote Config, or the dev override.
///
/// PRIVACY: the raw value is never logged or reported.
library;

import 'package:napstop/app/flavor.dart';
import 'package:napstop/core/telemetry/crash/crash_reporter.dart';
import 'package:napstop/core/telemetry/remote_config/remote_config_client.dart';
import 'package:napstop/features/monetization/domain/ads_config.dart';

/// Reported once per session when the active value is not usable.
final class AdsConfigInvalid implements SafeDiagnostic {
  const new();

  @override
  String toString() => 'AdsConfigInvalid($kAdsConfigKey)';
}

/// The `NAPSTOP_ADS_CONFIG` value to use: [raw] in the dev flavor when not
/// empty, else null (prod ignores it).
String? adsConfigDevOverride({
  required String raw,
  required AppFlavor flavor,
}) => flavor == AppFlavor.dev && raw.isNotEmpty ? raw : null;

final class AdsConfigSource {
  new(this._client, {this._crash, this.devOverride});

  final RemoteConfigClient _client;
  final CrashReporter? _crash;

  /// Replaces the Remote Config value when not null (see
  /// [adsConfigDevOverride]).
  final String? devOverride;

  bool _reportedInvalid = false;

  /// The active value, parsed. Synchronous; never throws. Invalid →
  /// [AdsConfig.off] and one `remoteConfigInvalid` non-fatal per session.
  AdsConfig current() {
    var raw = devOverride;
    if (raw == null) {
      try {
        raw = _client.getString(kAdsConfigKey);
      } on Object {
        raw = '';
      }
    }
    final parsed = parseAdsConfig(raw);
    if (parsed.invalid && !_reportedInvalid) {
      _reportedInvalid = true;
      _crash?.recordNonFatal(
        const AdsConfigInvalid(),
        null,
        NonFatalReason.remoteConfigInvalid,
      );
    }
    return parsed.config;
  }
}
