// T42.1 U10: parseAdsConfig, one case per row of §3.1.
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/features/monetization/domain/ads_config.dart';

void _invalid(String raw, String reason) {
  final r = parseAdsConfig(raw);
  expect(r.invalid, isTrue, reason: reason);
  expect(r.config, AdsConfig.off, reason: reason);
}

AdsConfig _valid(String raw) {
  final r = parseAdsConfig(raw);
  expect(r.invalid, isFalse, reason: raw);
  return r.config;
}

void main() {
  test('U10 empty → off, not invalid', () {
    final r = parseAdsConfig('');
    expect(r.invalid, isFalse);
    expect(r.config, AdsConfig.off);
    expect(AdsConfig.off.enabled, isFalse);
  });

  test('U10 invalid inputs → off + invalid', () {
    final long = '{"v":1,"x":"${'a' * 4200}"}';
    expect(long.length, greaterThan(kAdsConfigMaxChars));
    final cases = <String, String>{
      long: 'longer than 4096',
      '{"v":1,': 'JSON syntax',
      '[1]': 'root array',
      '"text"': 'root string',
      '{}': 'missing v',
      '{"v":2}': 'v = 2',
      '{"v":"1"}': 'v string',
      '{"v":1,"enabled":"true"}': 'enabled not bool',
      '{"v":1,"network":1}': 'network not bool',
      '{"v":1,"house":null}': 'house not bool',
      '{"v":1,"min_completed_trips":1.0}': 'min trips 1.0',
      '{"v":1,"min_completed_trips":1e0}': 'min trips 1e0',
      '{"v":1,"min_completed_trips":-1}': 'min trips -1',
      '{"v":1,"min_completed_trips":51}': 'min trips 51',
      '{"v":1,"min_completed_trips":"1"}': 'min trips string',
      '{"v":1,"slots":"home"}': 'slots not array',
      '{"v":1,"slots":[1]}': 'slots not strings',
      '{"v":1,"house_creatives":{}}': 'creatives not array',
    };
    for (final MapEntry(:key, :value) in cases.entries) {
      _invalid(key, value);
    }
  });

  // Review nit #4 (tester): the boundary itself, 4096 read / 4097 rejected,
  // both well-formed JSON so only the length decides.
  test('U10 exactly 4096 chars is still read, 4097 is not', () {
    const head = '{"v":1,"x":"';
    const tail = '"}';
    String sized(int length) =>
        '$head${'a' * (length - head.length - tail.length)}$tail';
    final atLimit = sized(kAdsConfigMaxChars);
    expect(atLimit.length, kAdsConfigMaxChars);
    expect(kAdsConfigMaxChars, 4096);
    expect(_valid(atLimit), AdsConfig.off);
    final enabledAtLimit = sized(kAdsConfigMaxChars)
        .replaceFirst('{"v":1,', '{"v":1,"enabled":true,');
    // Same length budget with the switch on: trim the padding to stay 4096.
    final trimmed = enabledAtLimit.replaceFirst(
      'a' * ('"enabled":true,'.length),
      '',
    );
    expect(trimmed.length, kAdsConfigMaxChars);
    expect(_valid(trimmed), const AdsConfig(enabled: true));
    final over = sized(kAdsConfigMaxChars + 1);
    expect(over.length, 4097);
    _invalid(over, '4097');
  });

  test('U10 full example (MVP 1.1)', () {
    expect(
      _valid(
        '{"v":1,"enabled":true,"network":true,"house":true,'
        '"min_completed_trips":1,"slots":["home","history"],'
        '"house_creatives":["pro_upsell"]}',
      ),
      const AdsConfig(enabled: true, network: true),
    );
  });

  test('U10 missing keys take defaults; unknown keys ignored', () {
    expect(_valid('{"v":1}'), AdsConfig.off);
    expect(
      _valid('{"v":1,"enabled":true,"future":{"a":[1]}}'),
      const AdsConfig(enabled: true),
    );
    expect(_valid('{"v":1.0}'), AdsConfig.off);
  });

  test('U10 bounds of min_completed_trips', () {
    expect(_valid('{"v":1,"min_completed_trips":0}').minCompletedTrips, 0);
    expect(_valid('{"v":1,"min_completed_trips":50}').minCompletedTrips, 50);
  });

  test('U10 unknown slot / creative names skipped', () {
    final c = _valid(
      '{"v":1,"slots":["tracking","history","history"],'
      '"house_creatives":["sponsor","pro_upsell"]}',
    );
    expect(c.slots, {AdSlotId.history});
    expect(c.houseCreatives, [HouseCreative.proUpsell]);
    expect(_valid('{"v":1,"slots":[]}').slots, isEmpty);
    expect(_valid('{"v":1,"house_creatives":["x"]}').houseCreatives, isEmpty);
  });

  test('U10 duplicate key: the last value wins', () {
    expect(_valid('{"v":1,"enabled":false,"enabled":true}').enabled, isTrue);
  });

  test('toString has no raw JSON', () {
    final c = _valid('{"v":1,"enabled":true}');
    expect(c.toString(), isNot(contains('"')));
    expect(c.toString(), contains('enabled: true'));
  });
}
