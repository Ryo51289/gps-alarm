import 'package:flutter/material.dart';
import 'package:napstop/core/design/design.dart';
import 'package:napstop/features/monetization/presentation/widgets/ad_label_row.dart';
import 'package:napstop/l10n/gen/app_localizations.dart';

/// NapStop's own banner (T42.1 §5.1, P0 creative `proUpsell`): label +
/// "Báo cáo", then a card inviting to buy Pro.
class HouseAdCard extends StatelessWidget {
  const new({
    required this.onReport,
    required this.onRemove,
    this.reportBusy = false,
    super.key,
  });

  final VoidCallback onReport;
  final VoidCallback onRemove;
  final bool reportBusy;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.napColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdLabelRow(onReport: onReport, reportBusy: reportBusy),
        NapCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: NapSpace.s12,
            children: [
              const NapIconTile(icon: NapIcons.smart, tone: NapTone.accent),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: NapSpace.s8,
                  children: [
                    Text(l.houseAdProTitle, style: context.napText.titleSmall),
                    Text(
                      l.houseAdProBody,
                      style: context.napText.bodyMedium!.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                    NapButton(
                      label: l.adRemove,
                      variant: NapButtonVariant.tonal,
                      size: NapButtonSize.small,
                      onPressed: onRemove,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
