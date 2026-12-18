import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:napstop/core/design/design.dart';
import 'package:napstop/core/trip/domain/favorite_route.dart';
import 'package:napstop/features/favorites/domain/favorite_logic.dart';
import 'package:napstop/features/favorites/presentation/favorite_strings.dart';
import 'package:napstop/l10n/gen/app_localizations.dart';

/// Minimum height of a favorite route row (T47 §10: ≥ 64 px).
const double kFavoriteRowMinHeight = 64;

/// One favorite route with its switch (T47 §2). The whole row toggles (D11);
/// long press opens the route sheet. Screen readers get one toggle node with
/// custom actions for the sheet entries.
class FavoriteRouteTile extends StatelessWidget {
  const new({
    required this.route,
    required this.state,
    required this.value,
    required this.onTap,
    required this.onLongPress,
    required this.onStartCustom,
    required this.onEdit,
    required this.onRemove,
    this.ringing = false,
    super.key,
  });

  final FavoriteRoute route;
  final FavoriteSwitchState state;

  /// The switch position (the target position while starting/stopping).
  final bool value;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onStartCustom;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  /// This route's trip rings (alarming, snoozed, overshot): a tap opens
  /// screen 4, it does not stop (D6), so the hint says so.
  final bool ringing;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.napColors;
    final locale = Localizations.localeOf(context);
    final loading = state == FavoriteSwitchState.loading;
    final enabled =
        state == FavoriteSwitchState.on || state == FavoriteSwitchState.off;
    final onTap = enabled ? this.onTap : null;
    final onLongPress = loading ? null : this.onLongPress;
    final title = l.favoriteDisplayLabel(route);
    final subtitleStyle = context.napText.bodySmall!.copyWith(
      color: c.textSecondary,
    );
    return Semantics(
      container: true,
      button: true,
      toggled: value,
      enabled: enabled,
      label: loading ? title : l.favoriteSemantics(route, state, locale),
      onTapHint: enabled
          ? (ringing
                ? l.favSwitchHintOpen
                : value
                ? l.favSwitchHintOff
                : l.favSwitchHintOn)
          : null,
      onTap: onTap,
      onLongPress: onLongPress,
      customSemanticsActions: loading
          ? null
          : {
              CustomSemanticsAction(label: l.favSheetStartCustom):
                  onStartCustom,
              CustomSemanticsAction(label: l.favSheetEdit): onEdit,
              CustomSemanticsAction(label: l.favSheetRemove): onRemove,
            },
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: kFavoriteRowMinHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: NapSpace.s16,
                vertical: NapSpace.s10,
              ),
              child: Row(
                spacing: NapSpace.s12,
                children: [
                  NapIconTile(
                    icon: favoriteIconData(route.icon),
                    tone: value ? NapTone.accent : NapTone.neutral,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      spacing: NapSpace.s2,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.napText.titleSmall,
                        ),
                        if (loading)
                          _LoadingBar(color: c.fill)
                        else
                          Text(
                            l.favoriteSubtitle(route, state, locale),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: subtitleStyle,
                          ),
                      ],
                    ),
                  ),
                  Switch(
                    value: value,
                    onChanged: onTap == null ? null : (_) => onTap(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Stand-in for the second line while the state is unknown.
class _LoadingBar extends StatelessWidget {
  const new({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: NapSpace.s12,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(NapRadii.r4),
      ),
    );
  }
}
