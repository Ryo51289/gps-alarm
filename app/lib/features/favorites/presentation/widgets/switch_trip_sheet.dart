import 'package:flutter/material.dart';
import 'package:napstop/core/design/design.dart';
import 'package:napstop/core/trip/domain/favorite_route.dart';
import 'package:napstop/features/favorites/domain/favorite_logic.dart';
import 'package:napstop/features/favorites/presentation/favorite_strings.dart';
import 'package:napstop/features/favorites/presentation/widgets/quick_start_warning_sheet.dart';
import 'package:napstop/l10n/gen/app_localizations.dart';

/// "Đổi sang tuyến {B}?" while another trip runs (T47 D7), with the
/// warnings of D4. Resolves to true for "Đổi tuyến".
Future<bool> showSwitchTripSheet(
  BuildContext context, {
  required FavoriteRoute target,
  required String currentName,
  required List<QuickStartWarning> warnings,
}) async {
  final confirmed = await showNapSheet<bool>(
    context: context,
    builder: (context) => SwitchTripSheet(
      target: target,
      currentName: currentName,
      warnings: warnings,
    ),
  );
  return confirmed ?? false;
}

class SwitchTripSheet extends StatelessWidget {
  const new({
    required this.target,
    required this.currentName,
    required this.warnings,
    super.key,
  });

  final FavoriteRoute target;
  final String currentName;
  final List<QuickStartWarning> warnings;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return NapSheetBody(
      title: l.favSwitchTitle(l.favoriteDisplayLabel(target)),
      subtitle: l.favSwitchBody(currentName, target.destination.name),
      primaryAction: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: NapSpace.s10,
        children: [
          NapButton(
            label: l.favSwitchConfirm,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          NapButton(
            label: l.favSwitchKeep,
            variant: NapButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
      children: [
        if (warnings.isNotEmpty) QuickStartWarningList(warnings: warnings),
      ],
    );
  }
}
