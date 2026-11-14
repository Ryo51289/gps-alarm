// T42.1 U13 (resolveEntitlement), U15 (Pro cache codec), U16 (ProOverride).
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/features/monetization/domain/ad_decision.dart';
import 'package:napstop/features/monetization/domain/entitlement.dart';

const int _now = 1763100000000;

void main() {
  group('U13 resolveEntitlement: cached × result (15 cases)', () {
    const cachedCases = <String, CachedPro?>{
      'null': null,
      'free': CachedPro(pro: false, verifiedAtMs: 1),
      'pro': CachedPro(pro: true, verifiedAtMs: 1),
    };
    for (final MapEntry(key: name, value: cached) in cachedCases.entries) {
      final cachedPro = cached?.pro ?? false;
      test('cached $name', () {
        final cases =
            <
              StoreEntitlementResult,
              ({Entitlement entitlement, CachedPro? cacheWrite})
            >{
              const StoreOwned(ProOwnership.purchased): (
                entitlement: const Entitlement(
                  status: ProStatus.pro,
                  ownership: ProOwnership.purchased,
                ),
                cacheWrite: const CachedPro(pro: true, verifiedAtMs: _now),
              ),
              const StoreOwned(ProOwnership.familyShared): (
                entitlement: const Entitlement(
                  status: ProStatus.pro,
                  ownership: ProOwnership.familyShared,
                ),
                cacheWrite: const CachedPro(pro: true, verifiedAtMs: _now),
              ),
              const StoreNotOwned(): (
                entitlement: const Entitlement(status: ProStatus.free),
                cacheWrite: const CachedPro(pro: false, verifiedAtMs: _now),
              ),
              const StorePending(): (
                entitlement: Entitlement(
                  status: cachedPro ? ProStatus.pro : ProStatus.free,
                  pending: true,
                ),
                cacheWrite: null,
              ),
              const StoreUnavailable(): (
                entitlement: Entitlement(
                  status: cachedPro ? ProStatus.pro : ProStatus.free,
                ),
                cacheWrite: null,
              ),
            };
        expect(cases.length, 5);
        for (final MapEntry(key: result, value: expected) in cases.entries) {
          final got = resolveEntitlement(
            cached: cached,
            result: result,
            nowMs: _now,
          );
          expect(got.entitlement, expected.entitlement, reason: '$result');
          expect(got.cacheWrite, expected.cacheWrite, reason: '$result');
        }
      });
    }
  });

  test('entitlementFromCache', () {
    expect(entitlementFromCache(null).status, ProStatus.free);
    expect(
      entitlementFromCache(const CachedPro(pro: false, verifiedAtMs: 0)).status,
      ProStatus.free,
    );
    expect(
      entitlementFromCache(const CachedPro(pro: true, verifiedAtMs: 0)).status,
      ProStatus.pro,
    );
    expect(Entitlement.unknown.status, ProStatus.unknown);
  });

  group('U15 Pro cache codec', () {
    test('round trip', () {
      for (final c in const [
        CachedPro(pro: true, verifiedAtMs: _now),
        CachedPro(pro: false, verifiedAtMs: 0),
      ]) {
        expect(decodeCachedPro(encodeCachedPro(c)), c);
      }
      expect(
        encodeCachedPro(const CachedPro(pro: true, verifiedAtMs: 5)),
        'pro=1;verifiedAt=5;v=1',
      );
    });

    test('empty, malformed, v=2 → null', () {
      for (final raw in [
        null,
        '',
        'pro=1',
        'pro=2;verifiedAt=5;v=1',
        'pro=1;verifiedAt=-5;v=1',
        'pro=1;verifiedAt=5;v=2',
        ' pro=1;verifiedAt=5;v=1',
        'pro=1;verifiedAt=5;v=1;x=1',
      ]) {
        expect(decodeCachedPro(raw), isNull, reason: '$raw');
      }
    });
  });

  group('U16 ProOverride.parse', () {
    test('dev applies on/off/auto, unknown → auto', () {
      expect(ProOverride.parse('on', devFlavor: true), ProOverride.on);
      expect(ProOverride.parse('off', devFlavor: true), ProOverride.off);
      expect(ProOverride.parse('auto', devFlavor: true), ProOverride.auto);
      expect(ProOverride.parse('ON', devFlavor: true), ProOverride.auto);
      expect(ProOverride.parse('', devFlavor: true), ProOverride.auto);
      expect(ProOverride.parse(null, devFlavor: true), ProOverride.auto);
    });

    test('prod is always auto', () {
      for (final raw in ['on', 'off', 'auto', 'x', null]) {
        expect(ProOverride.parse(raw, devFlavor: false), ProOverride.auto);
      }
    });

    test('apply', () {
      const free = Entitlement(status: ProStatus.free);
      expect(ProOverride.auto.apply(free), free);
      expect(ProOverride.on.apply(free).status, ProStatus.pro);
      expect(
        ProOverride.off
            .apply(
              const Entitlement(
                status: ProStatus.pro,
                ownership: ProOwnership.purchased,
              ),
            )
            .status,
        ProStatus.free,
      );
    });
  });

  test('product id', () {
    expect(kProProductId, 'app.napstop.pro.lifetime');
  });
}
