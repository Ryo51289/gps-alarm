// T42.1 U15: ad consent codec and version rules.
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/features/monetization/domain/ads_consent.dart';

void main() {
  test('U15 round trip', () {
    for (final choice in AdsConsentChoice.values) {
      for (final version in [0, 1, 7]) {
        final c = AdsConsent(choice: choice, version: version);
        expect(decodeAdsConsent(encodeAdsConsent(c)), c);
      }
    }
    expect(
      encodeAdsConsent(
        const AdsConsent(choice: AdsConsentChoice.granted, version: 1),
      ),
      'choice=granted;version=1',
    );
  });

  test('U15 null, empty, malformed → initial', () {
    for (final raw in [
      null,
      '',
      'choice=granted',
      'choice=yes;version=1',
      'choice=granted;version=-1',
      'choice=granted;version=1;x',
      'version=1;choice=granted',
    ]) {
      expect(decodeAdsConsent(raw), AdsConsent.initial, reason: '$raw');
    }
  });

  test('U15 answered / granted follow the text version', () {
    const v = kAdsConsentTextVersion;
    expect(adsConsentAnswered(AdsConsent.initial), isFalse);
    expect(
      adsConsentAnswered(
        const AdsConsent(choice: AdsConsentChoice.denied, version: v),
      ),
      isTrue,
    );
    expect(
      adsConsentAnswered(
        const AdsConsent(choice: AdsConsentChoice.granted, version: v - 1),
      ),
      isFalse,
      reason: 'older text: ask again',
    );
    expect(
      adsConsentAnswered(
        const AdsConsent(choice: AdsConsentChoice.unknown, version: v),
      ),
      isFalse,
    );
    expect(
      adsConsentGranted(
        const AdsConsent(choice: AdsConsentChoice.granted, version: v),
      ),
      isTrue,
    );
    expect(
      adsConsentGranted(
        const AdsConsent(choice: AdsConsentChoice.granted, version: v - 1),
      ),
      isFalse,
    );
    expect(
      adsConsentGranted(
        const AdsConsent(choice: AdsConsentChoice.denied, version: v),
      ),
      isFalse,
    );
  });
}
