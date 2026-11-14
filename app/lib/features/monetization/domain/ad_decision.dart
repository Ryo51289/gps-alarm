/// Whether an ad slot shows something, and what (T42.1 §3.3, D2/D3). Pure:
/// reads no provider, clock or platform. Anything not known yet (trip,
/// Pro, completed trips) shows nothing (fail-closed).
library;

import 'package:meta/meta.dart';
import 'package:napstop/features/monetization/domain/ads_config.dart';
import 'package:napstop/features/monetization/domain/ads_consent.dart';

enum TripPresence { none, active, unknown }

enum ProStatus { unknown, free, pro }

enum AdBlockReason {
  monetizationOff,
  proUnknown,
  pro,
  tripActive,
  tripUnknown,
  disabled,
  slotOff,
  tooEarly,
  noCreative,
}

@immutable
sealed class AdDecision {
  const new();
}

final class AdNone extends AdDecision {
  const new(this.reason);

  final AdBlockReason reason;

  @override
  bool operator ==(Object other) => other is AdNone && other.reason == reason;

  @override
  int get hashCode => Object.hash(AdNone, reason);

  @override
  String toString() => 'AdNone(${reason.name})';
}

final class AdConsentPrompt extends AdDecision {
  const new();

  @override
  bool operator ==(Object other) => other is AdConsentPrompt;

  @override
  int get hashCode => (AdConsentPrompt).hashCode;

  @override
  String toString() => 'AdConsentPrompt()';
}

final class AdNetwork extends AdDecision {
  const new();

  @override
  bool operator ==(Object other) => other is AdNetwork;

  @override
  int get hashCode => (AdNetwork).hashCode;

  @override
  String toString() => 'AdNetwork()';
}

final class AdHouse extends AdDecision {
  const new(this.creative);

  final HouseCreative creative;

  @override
  bool operator ==(Object other) =>
      other is AdHouse && other.creative == creative;

  @override
  int get hashCode => Object.hash(AdHouse, creative);

  @override
  String toString() => 'AdHouse(${creative.name})';
}

@immutable
final class AdInputs {
  const new({
    required this.slot,
    required this.monetizationUi,
    required this.pro,
    required this.trip,
    required this.completedTrips,
    required this.config,
    required this.consent,
    required this.networkAvailable,
    required this.networkFailed,
    required this.proPurchasable,
  });

  final AdSlotId slot;

  /// D1 flag.
  final bool monetizationUi;

  final ProStatus pro;

  final TripPresence trip;

  /// null = not known yet.
  final int? completedTrips;

  final AdsConfig config;

  final AdsConsent consent;

  /// An ad SDK is linked and usable on this platform.
  final bool networkAvailable;

  /// The SDK failed to init/load this session.
  final bool networkFailed;

  /// The store product loaded (house upsell needs it).
  final bool proPurchasable;

  AdInputs copyWith({
    AdSlotId? slot,
    bool? monetizationUi,
    ProStatus? pro,
    TripPresence? trip,
    int? Function()? completedTrips,
    AdsConfig? config,
    AdsConsent? consent,
    bool? networkAvailable,
    bool? networkFailed,
    bool? proPurchasable,
  }) => AdInputs(
    slot: slot ?? this.slot,
    monetizationUi: monetizationUi ?? this.monetizationUi,
    pro: pro ?? this.pro,
    trip: trip ?? this.trip,
    completedTrips: completedTrips == null
        ? this.completedTrips
        : completedTrips(),
    config: config ?? this.config,
    consent: consent ?? this.consent,
    networkAvailable: networkAvailable ?? this.networkAvailable,
    networkFailed: networkFailed ?? this.networkFailed,
    proPurchasable: proPurchasable ?? this.proPurchasable,
  );

  @override
  bool operator ==(Object other) =>
      other is AdInputs &&
      other.slot == slot &&
      other.monetizationUi == monetizationUi &&
      other.pro == pro &&
      other.trip == trip &&
      other.completedTrips == completedTrips &&
      other.config == config &&
      other.consent == consent &&
      other.networkAvailable == networkAvailable &&
      other.networkFailed == networkFailed &&
      other.proPurchasable == proPurchasable;

  @override
  int get hashCode => Object.hash(
    slot,
    monetizationUi,
    pro,
    trip,
    completedTrips,
    config,
    consent,
    networkAvailable,
    networkFailed,
    proPurchasable,
  );

  @override
  String toString() =>
      'AdInputs(${slot.name}, ui: $monetizationUi, ${pro.name}, '
      '${trip.name}, trips: $completedTrips, $config, $consent, '
      'network: $networkAvailable/$networkFailed, '
      'purchasable: $proPurchasable)';
}

/// The trip presence an ad slot may trust (T42.1 test report #1).
///
/// [followed] comes from the followed trip stream; it can be stale after the
/// slot was covered (the stream stops following while paused). [recheck] is
/// a native snapshot read for this showing of the slot (mount or return on
/// screen): null when none is used, [TripPresence.unknown] while it has
/// not answered. A trip seen by either source wins; otherwise anything not
/// known yet is unknown (fail-closed, D2).
TripPresence trustedTripPresence(
  TripPresence followed, {
  TripPresence? recheck,
}) {
  if (followed == TripPresence.active || recheck == TripPresence.active) {
    return TripPresence.active;
  }
  if (followed == TripPresence.unknown || recheck == TripPresence.unknown) {
    return TripPresence.unknown;
  }
  return TripPresence.none;
}

/// T42.1 §3.3, steps 1-9 in order; each step returns at once.
AdDecision decideAd(AdInputs i) {
  // 1
  if (!i.monetizationUi) {
    return const AdNone(AdBlockReason.monetizationOff);
  }
  // 2
  switch (i.pro) {
    case ProStatus.unknown:
      return const AdNone(AdBlockReason.proUnknown);
    case ProStatus.pro:
      return const AdNone(AdBlockReason.pro);
    case ProStatus.free:
      break;
  }
  // 3
  switch (i.trip) {
    case TripPresence.active:
      return const AdNone(AdBlockReason.tripActive);
    case TripPresence.unknown:
      return const AdNone(AdBlockReason.tripUnknown);
    case TripPresence.none:
      break;
  }
  final config = i.config;
  // 4
  if (!config.enabled) {
    return const AdNone(AdBlockReason.disabled);
  }
  // 5
  if (!config.slots.contains(i.slot)) {
    return const AdNone(AdBlockReason.slotOff);
  }
  // 6
  final trips = i.completedTrips;
  if (trips == null || trips < config.minCompletedTrips) {
    return const AdNone(AdBlockReason.tooEarly);
  }
  // 7
  if (config.network && i.networkAvailable && !i.networkFailed) {
    if (!adsConsentAnswered(i.consent)) {
      return const AdConsentPrompt();
    }
    if (adsConsentGranted(i.consent)) {
      return const AdNetwork();
    }
    // Denied: the house banner below.
  }
  // 8
  if (config.house) {
    final creatives = [
      for (final c in config.houseCreatives)
        if (c != HouseCreative.proUpsell || i.proPurchasable) c,
    ];
    if (creatives.isNotEmpty) {
      return AdHouse(creatives[i.slot.index % creatives.length]);
    }
  }
  // 9
  return const AdNone(AdBlockReason.noCreative);
}
