/// Build-time switches of T42.1 (D1). Every monetization UI is hidden unless
/// the build has `--dart-define=NAPSTOP_MONETIZATION=on` AND is the `dev`
/// flavor; prod is always off in P0.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:napstop/app/flavor.dart';

enum MonetizationUi {
  off,
  on;

  /// Exact `on` → [on]; anything else → [off].
  static MonetizationUi parse(String? raw) => raw == 'on' ? on : off;
}

/// `--dart-define=NAPSTOP_MONETIZATION=on|off`.
const String kMonetizationDefine = String.fromEnvironment(
  'NAPSTOP_MONETIZATION',
);

/// Dev only: `--dart-define=NAPSTOP_ADS_CONFIG=<json>` replaces the Remote
/// Config value of `ads_config`.
const String kAdsConfigDefine = String.fromEnvironment('NAPSTOP_ADS_CONFIG');

/// Dev only: `--dart-define=NAPSTOP_PRO=auto|on|off`.
const String kProOverrideDefine = String.fromEnvironment('NAPSTOP_PRO');

/// Dev only: `--dart-define=NAPSTOP_FAKE_STORE=ok|cancel|pending|fail|
/// unavailable` (scenario of the fake store).
const String kFakeStoreDefine = String.fromEnvironment('NAPSTOP_FAKE_STORE');

/// Dev only: `--dart-define=NAPSTOP_FAKE_AD_NETWORK=on|fail`.
const String kFakeAdNetworkDefine = String.fromEnvironment(
  'NAPSTOP_FAKE_AD_NETWORK',
);

/// D1 rule, for tests.
bool monetizationUiEnabledFor({
  required String? raw,
  required AppFlavor flavor,
}) => MonetizationUi.parse(raw) == MonetizationUi.on && flavor == AppFlavor.dev;

/// D1 for this build.
final bool kMonetizationUiEnabled = monetizationUiEnabledFor(
  raw: kMonetizationDefine,
  flavor: AppFlavor.current,
);

/// D1 flag; widget tests override it.
final monetizationUiProvider = Provider<bool>((ref) => kMonetizationUiEnabled);
