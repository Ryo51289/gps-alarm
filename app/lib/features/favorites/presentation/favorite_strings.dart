import 'package:flutter/widgets.dart';
import 'package:napstop/core/bridge/core_api.g.dart';
import 'package:napstop/core/design/design.dart';
import 'package:napstop/core/format/distance_format.dart';
import 'package:napstop/core/preferences/trip_settings.dart';
import 'package:napstop/core/trip/domain/favorite_route.dart';
import 'package:napstop/features/favorites/domain/favorite_logic.dart';
import 'package:napstop/l10n/gen/app_localizations.dart';

/// Display strings of the favorite routes (T47 §2, §11).
extension FavoriteStrings on AppLocalizations {
  String favoriteIconLabel(FavoriteIcon icon) => switch (icon) {
    FavoriteIcon.home => homeSlotHome,
    FavoriteIcon.hometown => homeSlotHometown,
    FavoriteIcon.work => homeSlotWork,
    FavoriteIcon.star => favIconOther,
  };

  /// The label; else Nhà/Quê/Công ty by icon; a star route without label
  /// shows its destination name.
  String favoriteDisplayLabel(FavoriteRoute f) =>
      f.label ??
      (f.icon == FavoriteIcon.star
          ? f.destination.name
          : favoriteIconLabel(f.icon));

  /// "Báo trước 1 km", "Báo trước 15 phút", "Thông minh 5 phút", or "Theo
  /// mặc định" when the route follows the defaults.
  String favoriteSummary(TripSettings? settings, Locale locale) {
    if (settings == null) {
      return favDefaults;
    }
    return switch (settings.mode) {
      AlarmModeMsg.distance => homeAlarmDistance(
        formatDistanceShort(
          settings.distanceThresholdM,
          locale.toLanguageTag(),
        ),
      ),
      AlarmModeMsg.time => homeAlarmTime(settings.timeThresholdMin),
      AlarmModeMsg.smart => favAlarmSmartMin(settings.smartTargetMin),
    };
  }

  /// Second line of a row: `{destination} · {summary}` (summary only when
  /// the name already is the destination); "Đang bật…"/"Đang dừng…" alone.
  String favoriteSubtitle(
    FavoriteRoute f,
    FavoriteSwitchState state,
    Locale locale,
  ) {
    final summary = switch (state) {
      FavoriteSwitchState.starting => favStarting,
      FavoriteSwitchState.stopping => favStopping,
      FavoriteSwitchState.on => favOn,
      _ => favoriteSummary(f.settings, locale),
    };
    if (state == FavoriteSwitchState.starting ||
        state == FavoriteSwitchState.stopping ||
        _nameIsDestination(f)) {
      return summary;
    }
    return favSubtitle(f.destination.name, summary);
  }

  /// Screen reader label: name, destination, summary.
  String favoriteSemantics(
    FavoriteRoute f,
    FavoriteSwitchState state,
    Locale locale,
  ) => favSwitchSemantics(
    favoriteDisplayLabel(f),
    f.destination.name,
    switch (state) {
      FavoriteSwitchState.starting => favStarting,
      FavoriteSwitchState.stopping => favStopping,
      FavoriteSwitchState.on => favOn,
      _ => favoriteSummary(f.settings, locale),
    },
  );

  static bool _nameIsDestination(FavoriteRoute f) =>
      f.label == null && f.icon == FavoriteIcon.star;
}

/// Icon of a favorite route.
IconData favoriteIconData(FavoriteIcon icon) => switch (icon) {
  FavoriteIcon.home => NapIcons.home,
  FavoriteIcon.hometown => NapIcons.place,
  FavoriteIcon.work => NapIcons.work,
  FavoriteIcon.star => NapIcons.star,
};
