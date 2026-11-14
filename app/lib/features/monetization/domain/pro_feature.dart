/// NapStop Pro features and the Pro gate (T42.1 §3.4, D9, D11). Pure Dart.
library;

import 'package:napstop/features/monetization/domain/ad_decision.dart';

/// D9. P0: false. T42.2 flips it when IAP ships (one-line change + test
/// update).
const bool kProGatesEnforced = false;

/// ADR-004 QĐ 2: exactly these. Adding one = ADR change (guard test U14).
enum ProFeature {
  noAds,
  commuteAutoStart,
  quickWidget,
  customSounds,
  unlimitedSavedPlaces,
}

/// D11: benefits the paywall may list in this build.
const List<ProFeature> kShippedProBenefits = [ProFeature.noAds];

/// True when [f] may be used. With the gates off every feature is open;
/// with them on only [ProStatus.pro] unlocks ([ProStatus.unknown] counts as
/// locked). Owners of a feature follow D10: lock only on an authoritative
/// "not owned", never because of a network error.
bool isProFeatureUnlocked(
  ProFeature f, {
  required ProStatus status,
  bool gatesEnforced = kProGatesEnforced,
}) => !gatesEnforced || status == ProStatus.pro;
