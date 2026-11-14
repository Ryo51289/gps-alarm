// T42.1 U14: Pro features and gate (ADR-004 QĐ 2, D9, D11).
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/features/monetization/domain/ad_decision.dart';
import 'package:napstop/features/monetization/domain/pro_feature.dart';

void main() {
  test('U14 exactly the five ADR features, in order', () {
    expect(ProFeature.values, const [
      ProFeature.noAds,
      ProFeature.commuteAutoStart,
      ProFeature.quickWidget,
      ProFeature.customSounds,
      ProFeature.unlimitedSavedPlaces,
    ]);
  });

  test('U14 shipped benefits ⊆ features; P0 = no ads only', () {
    expect(ProFeature.values, containsAll(kShippedProBenefits));
    expect(kShippedProBenefits, const [ProFeature.noAds]);
  });

  test('U14 gates off: every feature open for every status', () {
    for (final f in ProFeature.values) {
      for (final s in ProStatus.values) {
        // gatesEnforced defaults to kProGatesEnforced (false in P0).
        expect(isProFeatureUnlocked(f, status: s), isTrue);
        expect(
          // Explicit: stays true after T42.2 flips kProGatesEnforced.
          // ignore: avoid_redundant_argument_values
          isProFeatureUnlocked(f, status: s, gatesEnforced: false),
          isTrue,
        );
      }
    }
  });

  test('U14 gates on: only pro unlocks', () {
    for (final f in ProFeature.values) {
      for (final s in ProStatus.values) {
        expect(
          isProFeatureUnlocked(f, status: s, gatesEnforced: true),
          s == ProStatus.pro,
          reason: '$f $s',
        );
      }
    }
  });

  test('U14 P0: gates not enforced', () {
    expect(kProGatesEnforced, isFalse);
  });
}
