import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:napstop/core/design/design.dart';
import 'package:napstop/features/monetization/domain/ads_consent.dart';
import 'package:napstop/features/monetization/presentation/monetization_providers.dart';
import 'package:napstop/l10n/gen/app_localizations.dart';

/// Screen 12 "Quảng cáo từ Google" (T42.1 §5.4, D6): on = granted, off =
/// denied, unknown shows off. A failed write shows `adConsentSaveFailed`
/// and the switch goes back.
class AdsConsentSwitch extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<AdsConsentSwitch> createState() => _AdsConsentSwitchState();
}

class _AdsConsentSwitchState extends ConsumerState<AdsConsentSwitch> {
  /// The value being stored (shown at once); null when none.
  bool? _pending;

  Future<void> _set({required bool on}) async {
    final failed = AppLocalizations.of(context).adConsentSaveFailed;
    setState(() => _pending = on);
    try {
      await ref
          .read(adsConsentProvider.notifier)
          .set(on ? AdsConsentChoice.granted : AdsConsentChoice.denied);
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(failed), persist: false));
      }
    } finally {
      if (mounted) {
        setState(() => _pending = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final consent = ref.watch(adsConsentProvider);
    final stored = consent.value ?? AdsConsent.initial;
    return NapListGroup(
      children: [
        NapSwitchRow(
          title: l.settingsAdsConsent,
          subtitle: l.settingsAdsConsentHint,
          value: _pending ?? adsConsentGranted(stored),
          onChanged: consent.hasValue && _pending == null
              ? (v) => _set(on: v)
              : null,
        ),
      ],
    );
  }
}
