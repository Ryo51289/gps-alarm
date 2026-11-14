import 'package:napstop/features/monetization/domain/pro_feature.dart';
import 'package:napstop/l10n/gen/app_localizations.dart';

/// Display strings of ads and NapStop Pro (T42.1 §5.5).
extension MonetizationStrings on AppLocalizations {
  /// Paywall benefit row of [f] (only for `kShippedProBenefits`, D11).
  String proBenefitLabel(ProFeature f) => switch (f) {
    ProFeature.noAds => proBenefitNoAds,
    ProFeature.commuteAutoStart => proBenefitCommute,
    ProFeature.quickWidget => proBenefitWidget,
    ProFeature.customSounds => proBenefitSounds,
    ProFeature.unlimitedSavedPlaces => proBenefitPlaces,
  };
}
