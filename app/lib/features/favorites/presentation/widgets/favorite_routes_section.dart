import 'package:flutter/material.dart';
import 'package:napstop/core/design/design.dart';
import 'package:napstop/core/trip/domain/favorite_route.dart';
import 'package:napstop/features/favorites/data/favorite_providers.dart';
import 'package:napstop/features/favorites/domain/favorite_logic.dart';
import 'package:napstop/features/favorites/presentation/favorite_switch_controller.dart';
import 'package:napstop/features/favorites/presentation/widgets/favorite_route_tile.dart';
import 'package:napstop/l10n/gen/app_localizations.dart';

/// "Tuyến yêu thích" of screen 1 (T47 §2): rows with a switch, the empty
/// card, "Thêm tuyến", the switch failure banner.
class FavoriteRoutesSection extends StatelessWidget {
  const new({
    required this.view,
    required this.pending,
    required this.limit,
    required this.onTap,
    required this.onLongPress,
    required this.onStartCustom,
    required this.onEdit,
    required this.onRemove,
    required this.onAdd,
    this.switchFailure,
    this.onRetrySwitch,
    super.key,
  });

  final FavoritesView view;
  final FavoritePending? pending;

  /// Most routes the user may have (T47 D9).
  final int limit;
  final void Function(String id) onTap;
  final void Function(FavoriteRoute route) onLongPress;
  final void Function(FavoriteRoute route) onStartCustom;
  final void Function(FavoriteRoute route) onEdit;
  final void Function(FavoriteRoute route) onRemove;
  final VoidCallback onAdd;

  /// A switch left no trip for the new route (T47 §9): red banner.
  final SwitchFailureKind? switchFailure;
  final VoidCallback? onRetrySwitch;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final routes = view.routes;
    final canAdd = routes != null && routes.length < limit;
    final Widget body;
    if (view.loadError) {
      body = Text(
        l.favLoadError,
        style: context.napText.bodySmall!.copyWith(
          color: context.napColors.textSecondary,
        ),
      );
    } else if (routes == null) {
      body = const _LoadingGroup();
    } else if (routes.isEmpty) {
      body = _EmptyCard(onAdd: onAdd);
    } else {
      final states = switchStates(
        routes: routes,
        stateKnown: view.stateKnown,
        activeFavoriteId: view.activeFavoriteId,
        pending: pending,
      );
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: NapSpace.s10,
        children: [
          NapListGroup(
            children: [
              for (final r in routes)
                FavoriteRouteTile(
                  key: ValueKey('favorite-${r.id}'),
                  route: r,
                  state: states[r.id]!,
                  ringing:
                      r.id == view.activeFavoriteId &&
                      kRingingPhases.contains(view.active?.phase),
                  value: switch (states[r.id]!) {
                    FavoriteSwitchState.on ||
                    FavoriteSwitchState.starting => true,
                    FavoriteSwitchState.stopping ||
                    FavoriteSwitchState.off => false,
                    FavoriteSwitchState.disabled ||
                    FavoriteSwitchState.loading =>
                      r.id == view.activeFavoriteId,
                  },
                  onTap: () => onTap(r.id),
                  onLongPress: () => onLongPress(r),
                  onStartCustom: () => onStartCustom(r),
                  onEdit: () => onEdit(r),
                  onRemove: () => onRemove(r),
                ),
            ],
          ),
          if (canAdd)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: NapButton(
                label: l.favAdd,
                icon: NapIcons.add,
                variant: NapButtonVariant.secondary,
                size: NapButtonSize.medium,
                expand: false,
                onPressed: pending == null ? onAdd : null,
              ),
            ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (switchFailure case final kind?) ...[
          NapBanner(
            tone: NapTone.danger,
            announce: true,
            message: switch (kind) {
              SwitchFailureKind.newNotStarted => l.favSwitchStartFailedTitle,
              SwitchFailureKind.oldStillRunning => l.favSwitchOldStillRunning,
            },
            action: onRetrySwitch == null
                ? null
                : NapButton(
                    label: l.commonRetry,
                    variant: NapButtonVariant.secondary,
                    size: NapButtonSize.small,
                    expand: false,
                    onPressed: onRetrySwitch,
                  ),
          ),
          const SizedBox(height: NapSpace.s12),
        ],
        NapSectionHeader(l.favSection),
        const SizedBox(height: NapSpace.s10),
        body,
      ],
    );
  }
}

/// No route yet: explains the switch, offers "Thêm tuyến".
class _EmptyCard extends StatelessWidget {
  const new({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return NapCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: NapSpace.s8,
        children: [
          Text(l.favEmptyTitle, style: context.napText.titleSmall),
          Text(
            l.favEmptyBody,
            style: context.napText.bodySmall!.copyWith(
              color: context.napColors.textSecondary,
            ),
          ),
          const SizedBox(height: NapSpace.s4),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: NapButton(
              label: l.favAdd,
              icon: NapIcons.add,
              variant: NapButtonVariant.secondary,
              size: NapButtonSize.medium,
              expand: false,
              onPressed: onAdd,
            ),
          ),
        ],
      ),
    );
  }
}

/// The routes are not read yet: one placeholder row, nothing to tap.
class _LoadingGroup extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return NapListGroup(
      children: [
        SizedBox(
          height: kFavoriteRowMinHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: NapSpace.s16),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Container(
                width: 120,
                height: NapSpace.s12,
                decoration: BoxDecoration(
                  color: context.napColors.fill,
                  borderRadius: BorderRadius.circular(NapRadii.r4),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
