import 'package:flutter/foundation.dart';

/// The ad SDK as `decideAd` sees it (T42.1 D12). P0 links no SDK:
/// [NoAdNetwork]. T42.3 adds the AdMob port.
abstract interface class AdNetworkPort {
  /// An ad SDK is linked and usable on this platform.
  bool get available;

  /// The SDK failed to init/load in this session.
  ValueListenable<bool> get failed;
}

/// No ad SDK (every P0 build except the dev fake).
final class NoAdNetwork implements AdNetworkPort {
  new();

  final ValueNotifier<bool> _failed = ValueNotifier(false);

  @override
  bool get available => false;

  @override
  ValueListenable<bool> get failed => _failed;
}

/// Dev flavor with D1: a grey 50 dp box stands in for a banner
/// (`NAPSTOP_FAKE_AD_NETWORK=on`), or the SDK "fails" (`=fail`).
final class FakeAdNetwork implements AdNetworkPort {
  new({bool failed = false}) : _failed = ValueNotifier(failed);

  /// `NAPSTOP_FAKE_AD_NETWORK`: on → working, fail → failed; anything else →
  /// null (use [NoAdNetwork]).
  static FakeAdNetwork? fromDefine(String raw) => switch (raw) {
    'on' => FakeAdNetwork(),
    'fail' => FakeAdNetwork(failed: true),
    _ => null,
  };

  final ValueNotifier<bool> _failed;

  @override
  bool get available => true;

  @override
  ValueListenable<bool> get failed => _failed;

  /// Tests: the SDK fails during the session.
  void fail() => _failed.value = true;
}
