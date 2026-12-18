import 'package:flutter/material.dart';
import 'package:napstop/core/design/design.dart';
import 'package:napstop/features/favorites/domain/favorite_logic.dart';
import 'package:napstop/l10n/gen/app_localizations.dart';

/// "Kiểm tra trước khi ngủ" before a switch start (T47 D4): low battery
/// and/or silenced alarm, the same texts as the banners of screen 3.
/// Resolves to true for "Vẫn bắt đầu".
Future<bool> showQuickStartWarningSheet(
  BuildContext context,
  List<QuickStartWarning> warnings,
) async {
  final start = await showNapSheet<bool>(
    context: context,
    builder: (context) => QuickStartWarningSheet(warnings: warnings),
  );
  return start ?? false;
}

class QuickStartWarningSheet extends StatelessWidget {
  const new({required this.warnings, super.key});

  final List<QuickStartWarning> warnings;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return NapSheetBody(
      title: l.favWarnTitle,
      primaryAction: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: NapSpace.s10,
        children: [
          NapButton(
            label: l.favWarnStart,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          NapButton(
            label: l.favWarnCancel,
            variant: NapButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
      children: [QuickStartWarningList(warnings: warnings)],
    );
  }
}

/// The warnings as banners (also inside the switch sheet).
class QuickStartWarningList extends StatelessWidget {
  const new({required this.warnings, super.key});

  final List<QuickStartWarning> warnings;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: NapSpace.s12,
      children: [
        for (final w in warnings)
          switch (w) {
            LowBatteryWarning(:final pct) => NapBanner(
              tone: NapTone.warning,
              title: l.alarmSettingsBatteryLowTitle(pct),
              message: l.alarmSettingsBatteryLowBody,
            ),
            AlarmSilencedWarning() => NapBanner(
              tone: NapTone.warning,
              title: l.alarmSettingsAlarmMutedTitle,
              message: l.alarmSettingsAlarmMutedBody,
            ),
          },
      ],
    );
  }
}
