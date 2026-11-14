/// NapStop Pro entitlement without a backend (T42.1 §3.4, D8): a local cache
/// plus the store's answer. Pure Dart.
library;

import 'package:meta/meta.dart';
import 'package:napstop/features/monetization/domain/ad_decision.dart';

const String kProProductId = 'app.napstop.pro.lifetime';

/// Key-value store key of [CachedPro].
const String kProEntitlementKey = 'pro.entitlement';

enum ProOwnership { purchased, familyShared }

@immutable
sealed class StoreEntitlementResult {
  const new();
}

final class StoreOwned extends StoreEntitlementResult {
  const new(this.ownership);

  final ProOwnership ownership;

  @override
  bool operator ==(Object other) =>
      other is StoreOwned && other.ownership == ownership;

  @override
  int get hashCode => Object.hash(StoreOwned, ownership);

  @override
  String toString() => 'StoreOwned(${ownership.name})';
}

/// Authoritative "no".
final class StoreNotOwned extends StoreEntitlementResult {
  const new();

  @override
  bool operator ==(Object other) => other is StoreNotOwned;

  @override
  int get hashCode => (StoreNotOwned).hashCode;

  @override
  String toString() => 'StoreNotOwned()';
}

/// Android PENDING (T42.4).
final class StorePending extends StoreEntitlementResult {
  const new();

  @override
  bool operator ==(Object other) => other is StorePending;

  @override
  int get hashCode => (StorePending).hashCode;

  @override
  String toString() => 'StorePending()';
}

/// Error, offline, not signed in.
final class StoreUnavailable extends StoreEntitlementResult {
  const new();

  @override
  bool operator ==(Object other) => other is StoreUnavailable;

  @override
  int get hashCode => (StoreUnavailable).hashCode;

  @override
  String toString() => 'StoreUnavailable()';
}

/// KV [kProEntitlementKey] = `pro=<0|1>;verifiedAt=<ms>;v=1`.
@immutable
final class CachedPro {
  const new({required this.pro, required this.verifiedAtMs});

  final bool pro;
  final int verifiedAtMs;

  @override
  bool operator ==(Object other) =>
      other is CachedPro &&
      other.pro == pro &&
      other.verifiedAtMs == verifiedAtMs;

  @override
  int get hashCode => Object.hash(pro, verifiedAtMs);

  @override
  String toString() => 'CachedPro(pro: $pro, verifiedAtMs: $verifiedAtMs)';
}

const int _cacheVersion = 1;

final RegExp _cacheFormat = RegExp(
  r'^pro=([01]);verifiedAt=(\d{1,16});v=(\d{1,9})$',
);

String encodeCachedPro(CachedPro c) =>
    'pro=${c.pro ? 1 : 0};verifiedAt=${c.verifiedAtMs};v=$_cacheVersion';

/// null/malformed/v≠1 → null.
CachedPro? decodeCachedPro(String? raw) {
  final m = raw == null ? null : _cacheFormat.firstMatch(raw);
  if (m == null || int.parse(m[3]!) != _cacheVersion) {
    return null;
  }
  return CachedPro(pro: m[1] == '1', verifiedAtMs: int.parse(m[2]!));
}

@immutable
final class Entitlement {
  const new({required this.status, this.pending = false, this.ownership});

  static const Entitlement unknown = Entitlement(status: ProStatus.unknown);

  final ProStatus status;

  /// A purchase awaits payment.
  final bool pending;

  /// When known.
  final ProOwnership? ownership;

  @override
  bool operator ==(Object other) =>
      other is Entitlement &&
      other.status == status &&
      other.pending == pending &&
      other.ownership == ownership;

  @override
  int get hashCode => Object.hash(status, pending, ownership);

  @override
  String toString() =>
      'Entitlement(${status.name}, pending: $pending, ${ownership?.name})';
}

/// null → free; pro → pro.
Entitlement entitlementFromCache(CachedPro? c) =>
    Entitlement(status: c != null && c.pro ? ProStatus.pro : ProStatus.free);

/// D8. `cacheWrite` null = leave the cache as it is.
({Entitlement entitlement, CachedPro? cacheWrite}) resolveEntitlement({
  required CachedPro? cached,
  required StoreEntitlementResult result,
  required int nowMs,
}) => switch (result) {
  StoreOwned(:final ownership) => (
    entitlement: Entitlement(status: ProStatus.pro, ownership: ownership),
    cacheWrite: CachedPro(pro: true, verifiedAtMs: nowMs),
  ),
  StoreNotOwned() => (
    entitlement: const Entitlement(status: ProStatus.free),
    cacheWrite: CachedPro(pro: false, verifiedAtMs: nowMs),
  ),
  StorePending() => (
    entitlement: Entitlement(
      status: entitlementFromCache(cached).status,
      pending: true,
    ),
    cacheWrite: null,
  ),
  StoreUnavailable() => (
    entitlement: entitlementFromCache(cached),
    cacheWrite: null,
  ),
};

/// Dev-only override `--dart-define=NAPSTOP_PRO=auto|on|off`, applied after
/// [resolveEntitlement] and never written to the cache. Prod: always auto.
enum ProOverride {
  auto,
  on,
  off;

  /// Unknown → [auto]; [devFlavor] false → [auto].
  static ProOverride parse(String? raw, {required bool devFlavor}) {
    if (!devFlavor) {
      return auto;
    }
    return switch (raw) {
      'on' => on,
      'off' => off,
      _ => auto,
    };
  }

  Entitlement apply(Entitlement e) => switch (this) {
    auto => e,
    on => const Entitlement(
      status: ProStatus.pro,
      ownership: ProOwnership.purchased,
    ),
    off => const Entitlement(status: ProStatus.free),
  };
}
