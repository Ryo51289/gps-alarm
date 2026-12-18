import 'package:flutter/material.dart';
import 'package:napstop/core/design/design.dart';
import 'package:napstop/core/trip/domain/favorite_route.dart';
import 'package:napstop/features/favorites/presentation/favorite_strings.dart';
import 'package:napstop/l10n/gen/app_localizations.dart';

/// "Lưu vào" sheet of screen 2 (T23 §10, T47 §4): Nhà / Quê / Công ty with
/// what each route holds now, plus "Tuyến khác". Returns the chosen icon
/// (star = "Tuyến khác"), or null.
Future<FavoriteIcon?> showSavePlaceSheet(
  BuildContext context, {
  required List<FavoriteRoute> routes,
  required bool canAdd,
  required int limit,
}) => showNapSheet<FavoriteIcon>(
  context: context,
  builder: (context) =>
      SavePlaceSheet(routes: routes, canAdd: canAdd, limit: limit),
);

class SavePlaceSheet extends StatelessWidget {
  const new({
    required this.routes,
    required this.canAdd,
    required this.limit,
    super.key,
  });

  final List<FavoriteRoute> routes;

  /// False: rows that would create a route are locked (T47 D9).
  final bool canAdd;
  final int limit;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    void pop(FavoriteIcon icon) => Navigator.of(context).pop(icon);
    return NapSheetBody(
      title: l.destinationSaveSheetTitle,
      footnote: canAdd ? null : l.favLimitReached(limit),
      children: [
        for (final icon in const [
          FavoriteIcon.home,
          FavoriteIcon.hometown,
          FavoriteIcon.work,
        ])
          switch (routes.where((r) => r.icon == icon).firstOrNull) {
            final FavoriteRoute r => NapListRow(
              key: ValueKey('save-slot-${icon.name}'),
              leading: NapIconTile(icon: favoriteIconData(icon)),
              title: l.favoriteIconLabel(icon),
              subtitle: l.destinationSaveSheetCurrent(r.destination.name),
              onTap: () => pop(icon),
            ),
            null => NapListRow(
              key: ValueKey('save-slot-${icon.name}'),
              leading: NapIconTile(icon: favoriteIconData(icon)),
              title: l.favoriteIconLabel(icon),
              subtitle: l.destinationSaveSheetEmpty,
              onTap: canAdd ? () => pop(icon) : null,
            ),
          },
        NapListRow(
          key: const ValueKey('save-slot-star'),
          leading: NapIconTile(icon: favoriteIconData(FavoriteIcon.star)),
          title: l.destinationSaveSheetOther,
          onTap: canAdd ? () => pop(FavoriteIcon.star) : null,
        ),
      ],
    );
  }
}
