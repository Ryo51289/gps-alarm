// T42.1 U01-U09: decideAd (pure).
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/features/monetization/domain/ad_decision.dart';
import 'package:napstop/features/monetization/domain/ads_config.dart';
import 'package:napstop/features/monetization/domain/ads_consent.dart';

const AdsConfig _on = AdsConfig(enabled: true);
const AdsConfig _network = AdsConfig(enabled: true, network: true);

const AdsConsent _granted = AdsConsent(
  choice: AdsConsentChoice.granted,
  version: kAdsConsentTextVersion,
);
const AdsConsent _denied = AdsConsent(
  choice: AdsConsentChoice.denied,
  version: kAdsConsentTextVersion,
);

/// Everything allows a house banner on the home slot.
const AdInputs _base = AdInputs(
  slot: AdSlotId.home,
  monetizationUi: true,
  pro: ProStatus.free,
  trip: TripPresence.none,
  completedTrips: 1,
  config: _on,
  consent: AdsConsent.initial,
  networkAvailable: false,
  networkFailed: false,
  proPurchasable: true,
);

const AdDecision _house = AdHouse(HouseCreative.proUpsell);

AdNone _none(AdBlockReason r) => AdNone(r);

void main() {
  test('U01 one blocking step per row, in priority order', () {
    final rows = <(String, AdInputs, AdDecision)>[
      ('all ok → house', _base, _house),
      (
        '1 monetization off',
        _base.copyWith(monetizationUi: false),
        _none(AdBlockReason.monetizationOff),
      ),
      (
        '2 pro unknown',
        _base.copyWith(pro: ProStatus.unknown),
        _none(AdBlockReason.proUnknown),
      ),
      ('2 pro', _base.copyWith(pro: ProStatus.pro), _none(AdBlockReason.pro)),
      (
        '3 trip active',
        _base.copyWith(trip: TripPresence.active),
        _none(AdBlockReason.tripActive),
      ),
      (
        '3 trip unknown',
        _base.copyWith(trip: TripPresence.unknown),
        _none(AdBlockReason.tripUnknown),
      ),
      (
        '4 disabled',
        _base.copyWith(config: AdsConfig.off),
        _none(AdBlockReason.disabled),
      ),
      (
        '5 slot off',
        _base.copyWith(
          config: const AdsConfig(enabled: true, slots: {AdSlotId.history}),
        ),
        _none(AdBlockReason.slotOff),
      ),
      (
        '6 count unknown',
        _base.copyWith(completedTrips: () => null),
        _none(AdBlockReason.tooEarly),
      ),
      (
        '6 too early',
        _base.copyWith(completedTrips: () => 0),
        _none(AdBlockReason.tooEarly),
      ),
      (
        '7 consent prompt',
        _base.copyWith(config: _network, networkAvailable: true),
        const AdConsentPrompt(),
      ),
      (
        '7 network',
        _base.copyWith(
          config: _network,
          networkAvailable: true,
          consent: _granted,
        ),
        const AdNetwork(),
      ),
      (
        '8 house off → no creative',
        _base.copyWith(config: const AdsConfig(enabled: true, house: false)),
        _none(AdBlockReason.noCreative),
      ),
      (
        '8 no creatives listed',
        _base.copyWith(
          config: const AdsConfig(enabled: true, houseCreatives: []),
        ),
        _none(AdBlockReason.noCreative),
      ),
      (
        '9 upsell not purchasable',
        _base.copyWith(proPurchasable: false),
        _none(AdBlockReason.noCreative),
      ),
      (
        'priority: pro + trip active → pro',
        _base.copyWith(pro: ProStatus.pro, trip: TripPresence.active),
        _none(AdBlockReason.pro),
      ),
      (
        'priority: off + pro unknown → monetizationOff',
        _base.copyWith(monetizationUi: false, pro: ProStatus.unknown),
        _none(AdBlockReason.monetizationOff),
      ),
      (
        'priority: trip active + disabled → tripActive',
        _base.copyWith(trip: TripPresence.active, config: AdsConfig.off),
        _none(AdBlockReason.tripActive),
      ),
      (
        'priority: slot off + too early → slotOff',
        _base.copyWith(
          config: const AdsConfig(enabled: true, slots: {}),
          completedTrips: () => 0,
        ),
        _none(AdBlockReason.slotOff),
      ),
    ];
    expect(rows.length, greaterThanOrEqualTo(14));
    for (final (name, inputs, expected) in rows) {
      expect(decideAd(inputs), expected, reason: name);
    }
  });

  group('U02/U03 never an ad unless trip == none', () {
    final cases = <String, AdInputs>{
      'network': _base.copyWith(
        config: _network,
        networkAvailable: true,
        consent: _granted,
      ),
      'house': _base,
      'prompt': _base.copyWith(config: _network, networkAvailable: true),
    };
    for (final MapEntry(:key, :value) in cases.entries) {
      test(key, () {
        expect(decideAd(value), isNot(isA<AdNone>()));
        expect(
          decideAd(value.copyWith(trip: TripPresence.active)),
          _none(AdBlockReason.tripActive),
        );
        expect(
          decideAd(value.copyWith(trip: TripPresence.unknown)),
          _none(AdBlockReason.tripUnknown),
        );
      });
    }
  });

  test('U04 pro unknown / pro', () {
    expect(
      decideAd(_base.copyWith(pro: ProStatus.unknown)),
      _none(AdBlockReason.proUnknown),
    );
    expect(
      decideAd(_base.copyWith(pro: ProStatus.pro)),
      _none(AdBlockReason.pro),
    );
  });

  test('U05 minCompletedTrips = 1: null, 0, 1', () {
    expect(
      decideAd(_base.copyWith(completedTrips: () => null)),
      _none(AdBlockReason.tooEarly),
    );
    expect(
      decideAd(_base.copyWith(completedTrips: () => 0)),
      _none(AdBlockReason.tooEarly),
    );
    expect(decideAd(_base.copyWith(completedTrips: () => 1)), _house);
    expect(
      decideAd(
        _base.copyWith(
          config: const AdsConfig(enabled: true, minCompletedTrips: 0),
          completedTrips: () => 0,
        ),
      ),
      _house,
    );
  });

  test('U06 network consent branches', () {
    final net = _base.copyWith(config: _network, networkAvailable: true);
    expect(decideAd(net), const AdConsentPrompt());
    expect(
      decideAd(
        net.copyWith(
          consent: const AdsConsent(
            choice: AdsConsentChoice.granted,
            version: 0,
          ),
        ),
      ),
      const AdConsentPrompt(),
    );
    expect(decideAd(net.copyWith(consent: _granted)), const AdNetwork());
    expect(decideAd(net.copyWith(consent: _denied)), _house);
    expect(
      decideAd(net.copyWith(consent: _granted, networkFailed: true)),
      _house,
    );
  });

  test('U07 network off: never a consent prompt', () {
    for (final available in [true, false]) {
      final d = decideAd(_base.copyWith(networkAvailable: available));
      expect(d, isNot(isA<AdConsentPrompt>()));
      expect(d, _house);
    }
    expect(
      decideAd(_base.copyWith(config: _network)),
      _house,
      reason: 'network allowed but no SDK',
    );
  });

  test('U08 upsell needs a purchasable product, both slots', () {
    for (final slot in AdSlotId.values) {
      final i = _base.copyWith(slot: slot);
      expect(
        decideAd(i.copyWith(proPurchasable: false)),
        _none(AdBlockReason.noCreative),
      );
      expect(decideAd(i), _house);
    }
  });

  test('U09 monetization off with everything else allowed', () {
    expect(
      decideAd(
        _base.copyWith(
          monetizationUi: false,
          config: _network,
          networkAvailable: true,
          consent: _granted,
        ),
      ),
      _none(AdBlockReason.monetizationOff),
    );
  });

  test('toString holds no raw config', () {
    expect(_base.toString(), isNot(contains('{')));
    expect(_house.toString(), 'AdHouse(proUpsell)');
  });
}
