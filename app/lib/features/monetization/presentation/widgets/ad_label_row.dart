import 'package:flutter/material.dart';
import 'package:napstop/core/design/design.dart';
import 'package:napstop/l10n/gen/app_localizations.dart';

/// "Quảng cáo" label at the top of an ad slot (D5), with "Báo cáo" on the
/// right when [onReport] is given (the consent card has none).
class AdLabelRow extends StatelessWidget {
  const new({this.onReport, this.reportBusy = false, super.key});

  /// Null: no report button. The button stays (disabled) while a report
  /// opens: pass [reportBusy].
  final VoidCallback? onReport;

  final bool reportBusy;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.napColors;
    final onReport = this.onReport;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: NapSizes.minTouch),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l.adLabel,
              style: context.napText.bodySmall!.copyWith(
                color: c.textSecondary,
              ),
            ),
          ),
          if (onReport != null)
            Semantics(
              container: true,
              button: true,
              label: l.adReportSemantic,
              onTap: reportBusy ? null : onReport,
              excludeSemantics: true,
              child: NapButton(
                label: l.adReport,
                variant: NapButtonVariant.text,
                size: NapButtonSize.compact,
                onPressed: reportBusy ? null : onReport,
              ),
            ),
        ],
      ),
    );
  }
}
