import 'package:napstop/core/storage/key_value_store.dart';
import 'package:napstop/features/monetization/domain/ads_consent.dart';

/// Stored ad consent (T42.1 D6): ONE string key, one `setString` per answer
/// (like `TelemetryConsentStore`).
final class AdsConsentStore {
  new(this._kv);

  final KeyValueStore _kv;

  static const String consentKey = 'ads.consent';

  /// Any read error or malformed value → [AdsConsent.initial].
  Future<AdsConsent> read() async {
    try {
      return decodeAdsConsent(await _kv.getString(consentKey));
    } on Object {
      return AdsConsent.initial;
    }
  }

  /// Errors propagate.
  Future<void> write(AdsConsent c) =>
      _kv.setString(consentKey, encodeAdsConsent(c));
}
