/// Providers of ads and NapStop Pro (T42.1 §4). Nothing here reads or
/// writes a location; logs are level fine and carry no content.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart'
    show FutureProviderFamily, ProviderFamily;
import 'package:logging/logging.dart';
import 'package:napstop/app/clock.dart';
import 'package:napstop/app/flavor.dart';
import 'package:napstop/core/bridge/core_bridge.dart';
import 'package:napstop/core/bridge/core_bridge_provider.dart';
import 'package:napstop/core/logging/app_log.dart';
import 'package:napstop/core/storage/shared_preferences_key_value_store.dart';
import 'package:napstop/core/telemetry/telemetry_providers.dart';
import 'package:napstop/core/trip/trip_providers.dart';
import 'package:napstop/features/monetization/data/ad_network_port.dart';
import 'package:napstop/features/monetization/data/ads_config_source.dart';
import 'package:napstop/features/monetization/data/ads_consent_store.dart';
import 'package:napstop/features/monetization/data/entitlement_store.dart';
import 'package:napstop/features/monetization/data/fake_purchase_gateway.dart';
import 'package:napstop/features/monetization/data/monetization_flags.dart';
import 'package:napstop/features/monetization/data/unavailable_purchase_gateway.dart';
import 'package:napstop/features/monetization/domain/ad_decision.dart';
import 'package:napstop/features/monetization/domain/ads_config.dart';
import 'package:napstop/features/monetization/domain/ads_consent.dart';
import 'package:napstop/features/monetization/domain/entitlement.dart';
import 'package:napstop/features/monetization/domain/purchase_gateway.dart';

final Logger _log = AppLog.named('monetization');

// --- ads_config ---

/// One source per session (one `remoteConfigInvalid` non-fatal at most),
/// on the Remote Config client of `Telemetry`.
final adsConfigSourceProvider = Provider<AdsConfigSource>((ref) {
  final telemetry = ref.watch(telemetryProvider);
  return AdsConfigSource(
    telemetry.engineParams.client,
    crash: telemetry.crash,
    devOverride: adsConfigDevOverride(
      raw: kAdsConfigDefine,
      flavor: AppFlavor.current,
    ),
  );
});

/// The active `ads_config`; read again on each return to the foreground
/// (the value activated by the previous fetch).
final adsConfigProvider = Provider<AdsConfig>((ref) {
  final listener = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref.onDispose(listener.dispose);
  return ref.watch(adsConfigSourceProvider).current();
});

// --- ad consent ---

final adsConsentStoreProvider = Provider<AdsConsentStore>(
  (ref) => AdsConsentStore(ref.watch(keyValueStoreProvider)),
);

/// Thrown by [AdsConsentController.set] when the answer could not be
/// stored; the UI shows `adConsentSaveFailed`.
final class AdsConsentWriteFailed implements Exception {
  const new();

  @override
  String toString() => 'AdsConsentWriteFailed()';
}

final AsyncNotifierProvider<AdsConsentController, AdsConsent>
adsConsentProvider = AsyncNotifierProvider<AdsConsentController, AdsConsent>(
  AdsConsentController.new,
);

final class AdsConsentController extends AsyncNotifier<AdsConsent> {
  @override
  Future<AdsConsent> build() => ref.watch(adsConsentStoreProvider).read();

  /// Stores [choice] with the current text version, then puts it in force.
  /// A failed write keeps the previous state and throws
  /// [AdsConsentWriteFailed].
  Future<void> set(AdsConsentChoice choice) async {
    final next = AdsConsent(choice: choice, version: kAdsConsentTextVersion);
    try {
      await ref.read(adsConsentStoreProvider).write(next);
    } on Object catch (e) {
      _log.fine('ads consent write failed: ${e.runtimeType}');
      throw const AdsConsentWriteFailed();
    }
    if (ref.mounted) {
      state = AsyncData(next);
    }
  }
}

// --- store and entitlement ---

/// D1 on: the fake store (`NAPSTOP_FAKE_STORE`); otherwise no store.
final purchaseGatewayProvider = Provider<PurchaseGateway>(
  (ref) => ref.watch(monetizationUiProvider)
      ? FakePurchaseGateway.fromScenario(kFakeStoreDefine)
      : const UnavailablePurchaseGateway(),
);

final entitlementStoreProvider = Provider<EntitlementStore>(
  (ref) => EntitlementStore(ref.watch(keyValueStoreProvider)),
);

/// Dev-only `NAPSTOP_PRO`; prod is always auto.
final proOverrideProvider = Provider<ProOverride>(
  (ref) => ProOverride.parse(
    kProOverrideDefine,
    devFlavor: AppFlavor.current == AppFlavor.dev,
  ),
);

final NotifierProvider<EntitlementController, Entitlement> entitlementProvider =
    NotifierProvider<EntitlementController, Entitlement>(
      EntitlementController.new,
    );

/// D8: cache first, then the store at start and on each resume. A store
/// error keeps the cache; an authoritative "not owned" drops Pro. Never
/// calls [PurchaseGateway.restore] by itself.
final class EntitlementController extends Notifier<Entitlement> {
  late PurchaseGateway _gateway;
  late EntitlementStore _store;
  late ProOverride _override;
  late DateTime Function() _clock;

  CachedPro? _cached;
  bool _cacheRead = false;
  Future<void>? _inFlight;

  /// Bumped by a purchase/restore: an older query answer is dropped.
  int _epoch = 0;

  @override
  Entitlement build() {
    _gateway = ref.watch(purchaseGatewayProvider);
    _store = ref.watch(entitlementStoreProvider);
    _override = ref.watch(proOverrideProvider);
    _clock = ref.watch(clockProvider);
    _cached = null;
    _cacheRead = false;
    _inFlight = null;
    final listener = AppLifecycleListener(onResume: () => unawaited(refresh()));
    ref.onDispose(listener.dispose);
    unawaited(refresh());
    return Entitlement.unknown;
  }

  void _set(Entitlement e) {
    if (ref.mounted) {
      state = _override.apply(e);
    }
  }

  int get _nowMs => _clock().millisecondsSinceEpoch;

  /// One store query; while one runs, callers wait for it.
  Future<void> refresh() =>
      _inFlight ??= _query().whenComplete(() => _inFlight = null);

  Future<void> _query() async {
    if (!_cacheRead) {
      _cached = await _store.read();
      _cacheRead = true;
      if (!ref.mounted) {
        return;
      }
      if (state.status == ProStatus.unknown) {
        _set(entitlementFromCache(_cached));
      }
    }
    final epoch = _epoch;
    StoreEntitlementResult result;
    try {
      result = await _gateway.queryEntitlement();
    } on Object {
      result = const StoreUnavailable();
    }
    if (!ref.mounted || epoch != _epoch) {
      return;
    }
    final resolved = resolveEntitlement(
      cached: _cached,
      result: result,
      nowMs: _nowMs,
    );
    _set(resolved.entitlement);
    final write = resolved.cacheWrite;
    if (write != null) {
      await _writeCache(write);
    }
  }

  Future<void> _writeCache(CachedPro c) async {
    _cached = c;
    try {
      await _store.write(c);
    } on Object catch (e) {
      _log.fine('entitlement cache write failed: ${e.runtimeType}');
    }
  }

  Future<void> _becomePro() async {
    _epoch++;
    _set(
      const Entitlement(
        status: ProStatus.pro,
        ownership: ProOwnership.purchased,
      ),
    );
    await _writeCache(CachedPro(pro: true, verifiedAtMs: _nowMs));
  }

  /// The store sheet. success/alreadyOwned → Pro (+ cache); pending → the
  /// current status with `pending`.
  Future<PurchaseOutcome> buy() async {
    PurchaseOutcome outcome;
    try {
      outcome = await _gateway.buyPro();
    } on Object {
      outcome = PurchaseOutcome.failed;
    }
    if (!ref.mounted) {
      return outcome;
    }
    switch (outcome) {
      case PurchaseOutcome.success || PurchaseOutcome.alreadyOwned:
        await _becomePro();
      case PurchaseOutcome.pending:
        _set(
          Entitlement(
            status: entitlementFromCache(_cached).status,
            pending: true,
          ),
        );
      case PurchaseOutcome.cancelled ||
          PurchaseOutcome.failed ||
          PurchaseOutcome.unavailable:
        break;
    }
    return outcome;
  }

  /// User-initiated only. restored → Pro (+ cache).
  Future<RestoreOutcome> restore() async {
    RestoreOutcome outcome;
    try {
      outcome = await _gateway.restore();
    } on Object {
      outcome = RestoreOutcome.failed;
    }
    if (ref.mounted && outcome == RestoreOutcome.restored) {
      await _becomePro();
    }
    return outcome;
  }
}

/// The Pro product, loaded once per session (paywall "Thử lại" and each
/// paywall opening invalidate it). Null when the store has none.
final proProductProvider = FutureProvider<ProProduct?>((ref) async {
  try {
    return await ref.watch(purchaseGatewayProvider).loadProduct();
  } on Object {
    return null;
  }
});

// --- ad network ---

/// D12: no SDK in P0; the dev fake with D1 + `NAPSTOP_FAKE_AD_NETWORK`.
final adNetworkPortProvider = Provider<AdNetworkPort>((ref) {
  if (ref.watch(monetizationUiProvider)) {
    final fake = FakeAdNetwork.fromDefine(kFakeAdNetworkDefine);
    if (fake != null) {
      return fake;
    }
  }
  return NoAdNetwork();
});

/// [AdNetworkPort.failed], followed.
final adNetworkFailedProvider = Provider<bool>((ref) {
  final failed = ref.watch(adNetworkPortProvider).failed;
  void changed() => ref.invalidateSelf();
  failed.addListener(changed);
  ref.onDispose(() => failed.removeListener(changed));
  return failed.value;
});

// --- decision ---

/// One showing of an ad slot: `visit` is new each time a slot mounts or
/// returns on screen after a full-screen route covered it (unique per app run).
typedef AdSlotVisit = ({AdSlotId slot, int visit});

/// What [activeTripProvider] says, as a [TripPresence].
TripPresence followedTripPresence(AsyncValue<ActiveTripSummary?> trip) =>
    !trip.hasValue
    ? TripPresence.unknown
    : (trip.value == null ? TripPresence.none : TripPresence.active);

/// What [adTripRecheckProvider] says; unknown until it answers.
TripPresence recheckedTripPresence(AsyncValue<TripPresence> recheck) =>
    recheck.isLoading
    ? TripPresence.unknown
    : (recheck.value ?? TripPresence.unknown);

/// T42.1 test report #1: the native trip snapshot, read for each showing of
/// an ad slot: when it mounts (`visit == 0`, review round 2 #2: a slot
/// remounted on return, e.g. by a growing History list, would otherwise
/// trust a stale value) and each time it returns on screen. While a route
/// covers the shell, Riverpod pauses [activeTripProvider], which stops
/// following the updates: a trip started meanwhile is missed and the old
/// "no trip" value stays until its own re-read answers. This read is the
/// fresh answer the slot waits for. A failed read → unknown (no ad).
///
/// Review round 2 #1: the answer does not stick for the whole showing. Each
/// new value of [activeTripProvider] reads the snapshot again (unknown, so
/// no ad, until it answers), so a trip that ends while the slot stays on
/// screen (native alarm screen, notification "Dừng", arrival) brings the
/// slot back, and a stale value delivered on resume is checked against the
/// native side instead of being trusted.
final FutureProviderFamily<TripPresence, AdSlotVisit> adTripRecheckProvider =
    FutureProvider.autoDispose.family<TripPresence, AdSlotVisit>((
      ref,
      visit,
    ) async {
      final bridge = ref.watch(coreBridgeProvider);
      ref.listen(activeTripProvider, (_, _) => ref.invalidateSelf());
      try {
        final trip = await bridge.currentTrip();
        return trip == null || trip.state.phase == TripPhaseMsg.ended
            ? TripPresence.none
            : TripPresence.active;
      } on Object catch (e) {
        _log.fine('trip recheck failed: ${e.runtimeType}');
        return TripPresence.unknown;
      }
    });

/// What one showing of an ad slot shows (T42.1 §4). With D1 off nothing
/// else is read (no database, store or bridge access in the default build).
/// For each showing (mount, return on screen) the trip counts as unknown until
/// [adTripRecheckProvider] answers (test report #1). Any error → an empty
/// slot (logged at fine), never thrown into screens 1 and 11.
final ProviderFamily<AdDecision, AdSlotVisit> adDecisionProvider = Provider
    .autoDispose
    .family<AdDecision, AdSlotVisit>((ref, visit) {
      if (!ref.watch(monetizationUiProvider)) {
        return const AdNone(AdBlockReason.monetizationOff);
      }
      try {
        final trip = trustedTripPresence(
          followedTripPresence(ref.watch(activeTripProvider)),
          recheck: recheckedTripPresence(
            ref.watch(adTripRecheckProvider(visit)),
          ),
        );
        final completed = ref.watch(completedTripCountProvider);
        final consent = ref.watch(adsConsentProvider);
        final product = ref.watch(proProductProvider);
        final port = ref.watch(adNetworkPortProvider);
        return decideAd(
          AdInputs(
            slot: visit.slot,
            monetizationUi: true,
            pro: ref.watch(entitlementProvider).status,
            trip: trip,
            completedTrips: completed.hasValue ? completed.value : null,
            config: ref.watch(adsConfigProvider),
            consent: consent.hasValue
                ? consent.value ?? AdsConsent.initial
                : AdsConsent.initial,
            networkAvailable: port.available,
            networkFailed: ref.watch(adNetworkFailedProvider),
            proPurchasable: product.hasValue && product.value != null,
          ),
        );
      } on Object catch (e) {
        _log.fine('ad decision failed: ${e.runtimeType}');
        return const AdNone(AdBlockReason.disabled);
      }
    });
