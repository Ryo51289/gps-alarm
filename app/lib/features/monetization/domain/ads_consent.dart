/// Consent to the ad SDK (T42.1 §3.2, D6): separate from the telemetry
/// consent of T29. Pure Dart.
library;

import 'package:meta/meta.dart';

enum AdsConsentChoice { unknown, granted, denied }

/// Raise it → everyone is asked again.
const int kAdsConsentTextVersion = 1;

@immutable
final class AdsConsent {
  const new({required this.choice, required this.version});

  static const AdsConsent initial = AdsConsent(
    choice: AdsConsentChoice.unknown,
    version: 0,
  );

  final AdsConsentChoice choice;

  /// [kAdsConsentTextVersion] the user answered; 0 = never.
  final int version;

  @override
  bool operator ==(Object other) =>
      other is AdsConsent && other.choice == choice && other.version == version;

  @override
  int get hashCode => Object.hash(choice, version);

  @override
  String toString() => 'AdsConsent(${choice.name}, v$version)';
}

/// The user answered the current text.
bool adsConsentAnswered(AdsConsent c) =>
    c.choice != AdsConsentChoice.unknown && c.version >= kAdsConsentTextVersion;

/// The user allowed the ad SDK under the current text.
bool adsConsentGranted(AdsConsent c) =>
    c.choice == AdsConsentChoice.granted && c.version >= kAdsConsentTextVersion;

final RegExp _format = RegExp(
  r'^choice=(unknown|granted|denied);version=(\d{1,9})$',
);

/// `choice=<name>;version=<n>`.
String encodeAdsConsent(AdsConsent c) =>
    'choice=${c.choice.name};version=${c.version}';

/// null/malformed → [AdsConsent.initial].
AdsConsent decodeAdsConsent(String? raw) {
  final m = raw == null ? null : _format.firstMatch(raw);
  if (m == null) {
    return AdsConsent.initial;
  }
  return AdsConsent(
    choice: AdsConsentChoice.values.byName(m[1]!),
    version: int.parse(m[2]!),
  );
}
