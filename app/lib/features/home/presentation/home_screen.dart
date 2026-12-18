import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:napstop/app/clock.dart';
import 'package:napstop/app/router/app_routes.dart';
import 'package:napstop/core/design/design.dart';
import 'package:napstop/core/device/device_providers.dart';
import 'package:napstop/core/preferences/preferences_repository.dart';
import 'package:napstop/core/trip/data/favorite_routes_repository.dart';
import 'package:napstop/core/trip/domain/favorite_route.dart';
import 'package:napstop/core/trip/domain/trip_destination.dart';
import 'package:napstop/core/trip/domain/trip_draft.dart';
import 'package:napstop/core/trip/domain/trip_record.dart';
import 'package:napstop/core/trip/trip_providers.dart';
import 'package:napstop/features/alarm_settings/domain/alarm_settings_args.dart';
import 'package:napstop/features/alarm_settings/domain/trip_starter.dart';
import 'package:napstop/features/alarm_settings/presentation/alarm_settings_strings.dart';
import 'package:napstop/features/alarm_settings/presentation/widgets/start_blocked_sheet.dart';
import 'package:napstop/features/favorites/data/favorite_providers.dart';
import 'package:napstop/features/favorites/domain/favorite_logic.dart';
import 'package:napstop/features/favorites/presentation/favorite_strings.dart';
import 'package:napstop/features/favorites/presentation/favorite_switch_controller.dart';
import 'package:napstop/features/favorites/presentation/widgets/favorite_action_sheet.dart';
import 'package:napstop/features/favorites/presentation/widgets/favorite_routes_section.dart';
import 'package:napstop/features/favorites/presentation/widgets/quick_start_warning_sheet.dart';
import 'package:napstop/features/favorites/presentation/widgets/switch_trip_sheet.dart';
import 'package:napstop/features/home/domain/greeting.dart';
import 'package:napstop/features/home/presentation/home_providers.dart';
import 'package:napstop/features/home/presentation/home_strings.dart';
import 'package:napstop/features/home/presentation/widgets/active_trip_card.dart';
import 'package:napstop/features/home/presentation/widgets/readiness_card.dart';
import 'package:napstop/features/home/presentation/widgets/recent_trips_section.dart';
import 'package:napstop/features/monetization/domain/ads_config.dart';
import 'package:napstop/features/monetization/presentation/widgets/ad_slot.dart';
import 'package:napstop/features/onboarding/domain/start_check.dart';
import 'package:napstop/features/tracking/presentation/widgets/stop_confirm_sheet.dart';
import 'package:napstop/l10n/gen/app_localizations.dart';

/// Screen 1 "Trang chủ" (T22 §9, T47 §2: favorite routes with a switch).
class HomeScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    implements FavoriteFlowUi {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Permissions, volume or DND may have changed while away.
    _lifecycle = AppLifecycleListener(onResume: _refreshReadiness);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _refreshReadiness() {
    if (ref.read(deviceInfoProvider).hasError) {
      ref.invalidate(deviceInfoProvider);
    }
    ref.invalidate(readinessProvider);
  }

  bool get _tripRunning => ref.read(activeTripProvider).value != null;

  void _showSnack(String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      // persist: false: snack bars with an action hide by themselves too.
      ..showSnackBar(
        SnackBar(content: Text(text), action: action, persist: false),
      );
  }

  /// Screen 3 with [draft], unless a trip is running.
  void _openDraft(TripDraft draft) =>
      _openScreen3(() => context.openAlarmSettings(draft));

  /// Screen 3 with [args], unless a trip is running.
  void _openArgs(AlarmSettingsArgs args) =>
      _openScreen3(() => context.openAlarmSettingsWith(args));

  void _openScreen3(Future<void> Function() open) {
    if (_tripRunning) {
      final l = AppLocalizations.of(context);
      _showSnack(
        l.homeActiveTripBusy,
        action: SnackBarAction(
          label: l.homeActiveTripOpen,
          onPressed: openTracking,
        ),
      );
      return;
    }
    // T29: destination_selected (source, kind) is logged here.
    unawaited(open());
  }

  // --- Favorite routes (T47) ---

  FavoriteSwitchController get _switchController =>
      ref.read(favoriteSwitchControllerProvider.notifier);

  void _onFavoriteTap(String id) => unawaited(_switchController.tap(id, this));

  Future<void> _onFavoriteLongPress(FavoriteRoute route) async {
    final action = await showFavoriteActionSheet(context, route);
    if (!mounted) {
      return;
    }
    switch (action) {
      case FavoriteAction.startCustom:
        await _startCustom(route);
      case FavoriteAction.edit:
        await _editRoute(route);
      case FavoriteAction.remove:
        await _removeRoute(route);
      case null:
        break;
    }
  }

  /// "Bắt đầu với cài đặt khác": screen 3 prefilled with the route; the
  /// changes are for this trip only (T47 D11).
  Future<void> _startCustom(FavoriteRoute route) async {
    final defaults = await ref
        .read(preferencesRepositoryProvider)
        .loadTripDefaults();
    if (!mounted) {
      return;
    }
    _openArgs(
      AlarmSettingsArgs(
        draft: draftOf(route, DestinationSource.favorite),
        preset: settingsForStart(route, defaults),
      ),
    );
  }

  /// T47.1: "Sửa tuyến" picks another destination for the route (name, icon
  /// and settings kept). T47.2 replaces it with screen 3 in edit mode.
  Future<void> _editRoute(FavoriteRoute route) async {
    final l = AppLocalizations.of(context);
    final name = l.favoriteDisplayLabel(route);
    final destination = await ref.read(destinationPickerProvider)(
      context,
      name,
    );
    if (destination == null || !mounted) {
      return;
    }
    try {
      await ref
          .read(favoriteRoutesRepositoryProvider)
          .save(withDestination(route, destination), id: route.id);
    } on Object {
      if (mounted) {
        _showSnack(l.favSaveFailed);
      }
      return;
    }
    if (mounted) {
      _showSnack(l.favUpdated(name));
    }
  }

  Future<void> _removeRoute(FavoriteRoute route) async {
    final l = AppLocalizations.of(context);
    final wasOn = ref.read(favoritesViewProvider).activeFavoriteId == route.id;
    try {
      await ref.read(favoriteRoutesRepositoryProvider).remove(route.id);
    } on Object {
      if (mounted) {
        _showSnack(l.favSaveFailed);
      }
      return;
    }
    if (!mounted) {
      return;
    }
    final removed = l.favRemoved(l.favoriteDisplayLabel(route));
    _showSnack(
      wasOn ? '$removed ${l.favRemovedTripContinues}' : removed,
      action: SnackBarAction(
        label: l.commonUndo,
        onPressed: () => unawaited(_restoreRoute(route)),
      ),
    );
  }

  Future<void> _restoreRoute(FavoriteRoute route) async {
    final failed = AppLocalizations.of(context).favSaveFailed;
    try {
      await ref.read(favoriteRoutesRepositoryProvider).restore(route);
    } on Object {
      if (mounted) {
        _showSnack(failed);
      }
    }
  }

  /// "Thêm tuyến" (T47.1): screen 2 as a picker, then a new route with the
  /// trip defaults and the first free icon. T47.2 adds screen 3 in between.
  Future<void> _addRoute() async {
    final l = AppLocalizations.of(context);
    final destination = await ref.read(destinationPickerProvider)(
      context,
      l.favNewRouteTarget,
    );
    if (destination == null || !mounted) {
      return;
    }
    final repo = ref.read(favoriteRoutesRepositoryProvider);
    final limit = ref.read(favoriteLimitProvider);
    try {
      if (await repo.byDestination(destination) != null) {
        if (mounted) {
          _showSnack(l.favAlready);
        }
        return;
      }
      final routes = ref.read(favoritesViewProvider).routes ?? const [];
      if (!canAddFavorite(
        routes.length,
        proUnlocked: limit > kFreeFavoriteRoutes,
      )) {
        if (mounted) {
          _showSnack(l.favLimitReached(limit));
        }
        return;
      }
      final input = FavoriteRouteInput(
        icon: firstFreeIcon(routes),
        destination: destination,
      );
      await repo.save(input);
      if (mounted) {
        _showSnack(
          l.favSaved(
            input.icon == FavoriteIcon.star
                ? destination.name
                : l.favoriteIconLabel(input.icon),
          ),
        );
      }
    } on FavoriteLimitException {
      if (mounted) {
        _showSnack(l.favLimitReached(limit));
      }
    } on Object {
      if (mounted) {
        _showSnack(l.favSaveFailed);
      }
    }
  }

  // --- FavoriteFlowUi ---

  @override
  void openTracking() => context.openTracking();

  @override
  Future<bool> confirmStop(String destinationName) =>
      showStopConfirmSheet(context, destination: destinationName);

  @override
  Future<bool> confirmWarnings(List<QuickStartWarning> warnings) =>
      showQuickStartWarningSheet(context, warnings);

  @override
  Future<bool> confirmSwitch({
    required FavoriteRoute target,
    required String currentName,
    required List<QuickStartWarning> warnings,
  }) => showSwitchTripSheet(
    context,
    target: target,
    currentName: currentName,
    warnings: warnings,
  );

  @override
  Future<bool> showBlocked(List<StartRequirement> missing) =>
      showStartBlockedSheet(context, missing);

  @override
  Future<void> openOnboarding() => _openOnboarding();

  @override
  void showStartError(StartError error, {VoidCallback? retry}) {
    final l = AppLocalizations.of(context);
    _showSnack(
      l.startError(error),
      action: retry == null
          ? null
          : SnackBarAction(label: l.commonRetry, onPressed: retry),
    );
  }

  @override
  void showStopFailed({VoidCallback? retry}) {
    final l = AppLocalizations.of(context);
    _showSnack(
      l.favStopFailed,
      action: retry == null
          ? null
          : SnackBarAction(label: l.commonRetry, onPressed: retry),
    );
  }

  @override
  void announce({FavoriteRoute? startedRoute}) {
    final l = AppLocalizations.of(context);
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        startedRoute == null
            ? l.favAnnounceOff
            : l.favAnnounceOn(startedRoute.destination.name),
        Directionality.of(context),
      ),
    );
  }

  void _onRecentTap(TripRecord record) =>
      _openDraft(TripDraft.fromRecord(record));

  Future<void> _openOnboarding() async {
    await context.openOnboarding();
    if (mounted) {
      _refreshReadiness();
    }
  }

  Future<void> _openBatteryGuide() async {
    await context.openBatteryGuide();
    if (mounted) {
      _refreshReadiness();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final greeting = greetingFor(ref.watch(clockProvider)());
    final activeTrip = ref.watch(activeTripProvider).value;
    final favorites = ref.watch(favoritesViewProvider);
    final pending = ref.watch(favoriteSwitchControllerProvider);
    final failure = ref.watch(switchFailureProvider);
    final recentTrips = ref.watch(recentTripsProvider);
    final readiness = ref.watch(readinessProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            NapSpace.page,
            NapSpace.s24,
            NapSpace.page,
            NapSpace.s16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _HomeHeader(greeting: l.greeting(greeting), title: l.homeTitle),
              if (activeTrip != null) ...[
                const SizedBox(height: NapSpace.section),
                ActiveTripCard(
                  destinationName: activeTrip.destinationName,
                  onOpen: openTracking,
                ),
              ],
              const SizedBox(height: NapSpace.section),
              FavoriteRoutesSection(
                view: favorites,
                pending: pending,
                limit: ref.watch(favoriteLimitProvider),
                onTap: _onFavoriteTap,
                onLongPress: (r) => unawaited(_onFavoriteLongPress(r)),
                onStartCustom: (r) => unawaited(_startCustom(r)),
                onEdit: (r) => unawaited(_editRoute(r)),
                onRemove: (r) => unawaited(_removeRoute(r)),
                onAdd: () => unawaited(_addRoute()),
                switchFailure:
                    failure != null &&
                        favorites.routeById(failure.routeId) != null
                    ? failure.kind
                    : null,
                onRetrySwitch: failure == null
                    ? null
                    : () => _onFavoriteTap(failure.routeId),
              ),
              const SizedBox(height: NapSpace.section),
              NapSearchField(
                hint: l.homeSearchHint,
                readOnly: true,
                onTap: () => unawaited(context.openDestinationSearch()),
              ),
              const SizedBox(height: NapSpace.section),
              NapSectionHeader(l.homeRecentSection),
              const SizedBox(height: NapSpace.s10),
              if (recentTrips.hasValue || recentTrips.hasError)
                RecentTripsSection(
                  trips: recentTrips.hasError ? null : recentTrips.value,
                  onTap: _onRecentTap,
                ),
              const SizedBox(height: NapSpace.section),
              ReadinessCard(
                readiness: readiness,
                onRetry: _refreshReadiness,
                onOpenPermissions: () => unawaited(_openOnboarding()),
                onOpenBatteryGuide: () => unawaited(_openBatteryGuide()),
              ),
              // T42.1 D4: the last child; nothing (no space) without an ad.
              const AdSlot(slot: AdSlotId.home),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const new({required this.greeting, required this.title});

  final String greeting;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: NapSpace.s4,
      children: [
        Text(
          greeting,
          style: context
              .napStyle(NapTypography.body14)
              .copyWith(color: context.napColors.textSecondary),
        ),
        Semantics(
          header: true,
          child: Text(
            title,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: context.napText.headlineMedium,
          ),
        ),
      ],
    );
  }
}
