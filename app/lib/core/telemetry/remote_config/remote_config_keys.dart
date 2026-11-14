/// Remote Config keys owned by features but listed in the in-app defaults
/// (`kRemoteConfigDefaults`). Kept in core so core never imports a feature.
library;

/// `ads_config` (T42.1 §3.1): one JSON string, parsed by the monetization
/// feature (`parseAdsConfig`).
const String kAdsConfigKey = 'ads_config';
