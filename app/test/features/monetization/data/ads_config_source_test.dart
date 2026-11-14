// T42.1 U11, U12: AdsConfigSource (Remote Config + dev override).
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/app/flavor.dart';
import 'package:napstop/core/telemetry/crash/crash_reporter.dart';
import 'package:napstop/core/telemetry/remote_config/engine_params_source.dart';
import 'package:napstop/features/monetization/data/ads_config_source.dart';
import 'package:napstop/features/monetization/domain/ads_config.dart';

import '../../../core/telemetry/telemetry_fakes.dart';

void main() {
  test('U11 broken JSON 3 times → off, one non-fatal, no raw value', () {
    const raw = '{"v":1,"enabled":tru SECRET';
    final client = FakeRemoteConfigClient(raw);
    final sink = RecordingCrashSink();
    final source = AdsConfigSource(client, crash: CrashReporter(sink));
    for (var i = 0; i < 3; i++) {
      expect(source.current(), AdsConfig.off);
    }
    expect(sink.errors, hasLength(1));
    expect(sink.errors.single.reason, NonFatalReason.remoteConfigInvalid.name);
    expect(sink.errors.single.error.toString(), contains('AdsConfigInvalid'));
    for (final text in sink.allText) {
      expect(text, isNot(contains('SECRET')));
      expect(text, isNot(contains('{')));
    }
    expect(const AdsConfigInvalid().toString(), 'AdsConfigInvalid(ads_config)');
  });

  test('U11 valid value, empty value, getString error', () {
    final client = FakeRemoteConfigClient('{"v":1,"enabled":true}');
    final sink = RecordingCrashSink();
    final source = AdsConfigSource(client, crash: CrashReporter(sink));
    expect(source.current().enabled, isTrue);
    client.value = '';
    expect(source.current(), AdsConfig.off);
    client.getError = StateError('boom');
    expect(source.current(), AdsConfig.off);
    expect(sink.errors, isEmpty);
  });

  test('U12 dev override only in the dev flavor', () {
    const json = '{"v":1,"enabled":true,"house":true}';
    expect(adsConfigDevOverride(raw: json, flavor: AppFlavor.dev), json);
    expect(adsConfigDevOverride(raw: json, flavor: AppFlavor.prod), isNull);
    expect(adsConfigDevOverride(raw: '', flavor: AppFlavor.dev), isNull);

    final client = FakeRemoteConfigClient();
    final dev = AdsConfigSource(
      client,
      devOverride: adsConfigDevOverride(raw: json, flavor: AppFlavor.dev),
    );
    expect(dev.current().enabled, isTrue);
    final prod = AdsConfigSource(
      client,
      devOverride: adsConfigDevOverride(raw: json, flavor: AppFlavor.prod),
    );
    expect(prod.current(), AdsConfig.off);
  });

  test('Remote Config defaults include ads_config = empty', () {
    expect(kRemoteConfigDefaults[kAdsConfigKey], '');
    expect(kRemoteConfigDefaults['trip_engine_params'], '');
  });
}
