import 'package:flutter/material.dart';
import 'package:napstop/core/design/design.dart';
import 'package:napstop/core/trip/domain/favorite_route.dart';
import 'package:napstop/features/favorites/presentation/favorite_strings.dart';
import 'package:napstop/l10n/gen/app_localizations.dart';

enum FavoriteAction { startCustom, edit, remove }

/// Long-press sheet of a favorite route (T47 D11).
Future<FavoriteAction?> showFavoriteActionSheet(
  BuildContext context,
  FavoriteRoute route,
) => showNapSheet<FavoriteAction>(
  context: context,
  builder: (context) => FavoriteActionSheet(route: route),
);

class FavoriteActionSheet extends StatelessWidget {
  const new({required this.route, super.key});

  final FavoriteRoute route;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    void pop(FavoriteAction a) => Navigator.of(context).pop(a);
    return NapSheetBody(
      title: l.favoriteDisplayLabel(route),
      subtitle: route.destination.name,
      children: [
        NapListGroup(
          children: [
            NapListRow(
              title: l.favSheetStartCustom,
              leading: const NapIconTile(icon: NapIcons.settings),
              onTap: () => pop(FavoriteAction.startCustom),
            ),
            NapListRow(
              title: l.favSheetEdit,
              leading: const NapIconTile(icon: NapIcons.place),
              onTap: () => pop(FavoriteAction.edit),
            ),
            NapListRow(
              title: l.favSheetRemove,
              leading: const NapIconTile(
                icon: NapIcons.error,
                tone: NapTone.danger,
              ),
              onTap: () => pop(FavoriteAction.remove),
            ),
          ],
        ),
      ],
    );
  }
}
