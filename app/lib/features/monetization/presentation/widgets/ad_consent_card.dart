import 'package:flutter/material.dart';
import 'package:napstop/core/design/design.dart';
import 'package:napstop/features/monetization/presentation/widgets/ad_label_row.dart';
import 'package:napstop/l10n/gen/app_localizations.dart';

/// Text scale above which the two answers stack.
const double kAdConsentStackScale = 1.3;

/// Ad consent asked inside the slot (T42.1 D3, §5.1): label (no report
/// button), title, body, "Đồng ý" and "Không, cảm ơn" with the SAME size
/// and style (no nudge), then "Bỏ quảng cáo".
class AdConsentCard extends StatelessWidget {
  const new({
    required this.onAllow,
    required this.onDeny,
    required this.onRemove,
    this.busy = false,
    super.key,
  });

  final VoidCallback onAllow;
  final VoidCallback onDeny;
  final VoidCallback onRemove;

  /// An answer is being stored: both answers disabled.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.napColors;
    final stacked =
        MediaQuery.textScalerOf(context).scale(1) > kAdConsentStackScale;
    final allow = NapButton(
      label: l.adConsentAllow,
      variant: NapButtonVariant.secondary,
      size: NapButtonSize.small,
      expand: true,
      onPressed: busy ? null : onAllow,
    );
    final deny = NapButton(
      label: l.adConsentDeny,
      variant: NapButtonVariant.secondary,
      size: NapButtonSize.small,
      expand: true,
      onPressed: busy ? null : onDeny,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AdLabelRow(),
        NapCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: NapSpace.s10,
            children: [
              Text(l.adConsentTitle, style: context.napText.titleSmall),
              Text(
                l.adConsentBody,
                style: context.napText.bodyMedium!.copyWith(
                  color: c.textSecondary,
                ),
              ),
              if (stacked)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: NapSpace.s8,
                  children: [allow, deny],
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: NapSpace.s8,
                  children: [
                    Expanded(child: allow),
                    Expanded(child: deny),
                  ],
                ),
              Align(
                child: NapButton(
                  label: l.adRemove,
                  variant: NapButtonVariant.text,
                  size: NapButtonSize.compact,
                  onPressed: onRemove,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
