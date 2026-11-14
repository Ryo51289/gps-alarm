import 'dart:async';

import 'package:napstop/features/monetization/domain/entitlement.dart';
import 'package:napstop/features/monetization/domain/purchase_gateway.dart';

/// Price shown by the fake store (already formatted, like a real store).
const String kFakeProDisplayPrice = '79.000 ₫';

/// Store double for the dev flavor with D1 on, and for tests (T42.1 §4).
/// The "owned" state lives in memory for the session: after a successful
/// [buyPro] (or [restore] → restored) [queryEntitlement] answers
/// `StoreOwned(purchased)`.
final class FakePurchaseGateway implements PurchaseGateway {
  new({
    this.productAvailable = true,
    this.familyShareable = true,
    this.buyResult = PurchaseOutcome.success,
    this.restoreResult = RestoreOutcome.nothingFound,
    this.entitlement = const StoreNotOwned(),
    this.delay = Duration.zero,
  });

  /// `NAPSTOP_FAKE_STORE` scenario: ok | cancel | pending | fail |
  /// unavailable; anything else → ok.
  factory fromScenario(String? raw) => switch (raw) {
    'cancel' => FakePurchaseGateway(buyResult: PurchaseOutcome.cancelled),
    'pending' => FakePurchaseGateway(buyResult: PurchaseOutcome.pending),
    'fail' => FakePurchaseGateway(
      buyResult: PurchaseOutcome.failed,
      restoreResult: RestoreOutcome.failed,
    ),
    'unavailable' => FakePurchaseGateway(
      productAvailable: false,
      buyResult: PurchaseOutcome.unavailable,
      restoreResult: RestoreOutcome.failed,
      entitlement: const StoreUnavailable(),
    ),
    _ => FakePurchaseGateway(restoreResult: RestoreOutcome.restored),
  };

  bool productAvailable;
  bool familyShareable;
  PurchaseOutcome buyResult;
  RestoreOutcome restoreResult;

  /// Answer of [queryEntitlement] while not [owned].
  StoreEntitlementResult entitlement;

  /// Wait before each answer.
  Duration delay;

  /// When set, [queryEntitlement] waits for it (tests of overlapping
  /// queries).
  Completer<void>? queryGate;

  /// Bought (or restored) in this session.
  bool owned = false;

  int loadCalls = 0;
  int buyCalls = 0;
  int restoreCalls = 0;
  int queryCalls = 0;

  Future<void> _wait() =>
      delay == Duration.zero ? Future<void>.value() : Future.delayed(delay);

  @override
  Future<ProProduct?> loadProduct() async {
    loadCalls++;
    await _wait();
    return productAvailable
        ? ProProduct(
            id: kProProductId,
            displayPrice: kFakeProDisplayPrice,
            familyShareable: familyShareable,
          )
        : null;
  }

  @override
  Future<PurchaseOutcome> buyPro() async {
    buyCalls++;
    await _wait();
    final result = buyResult;
    if (result == PurchaseOutcome.success ||
        result == PurchaseOutcome.alreadyOwned) {
      owned = true;
    }
    return result;
  }

  @override
  Future<RestoreOutcome> restore() async {
    restoreCalls++;
    await _wait();
    final result = owned ? RestoreOutcome.restored : restoreResult;
    if (result == RestoreOutcome.restored) {
      owned = true;
    }
    return result;
  }

  @override
  Future<StoreEntitlementResult> queryEntitlement() async {
    queryCalls++;
    await _wait();
    await queryGate?.future;
    return owned ? const StoreOwned(ProOwnership.purchased) : entitlement;
  }
}
