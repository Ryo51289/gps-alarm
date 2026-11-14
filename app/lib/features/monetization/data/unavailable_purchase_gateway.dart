import 'package:napstop/features/monetization/domain/entitlement.dart';
import 'package:napstop/features/monetization/domain/purchase_gateway.dart';

/// P0: every build without D1 has no store (T42.2 adds the real one).
final class UnavailablePurchaseGateway implements PurchaseGateway {
  const new();

  @override
  Future<ProProduct?> loadProduct() async => null;

  @override
  Future<PurchaseOutcome> buyPro() async => PurchaseOutcome.unavailable;

  @override
  Future<RestoreOutcome> restore() async => RestoreOutcome.failed;

  @override
  Future<StoreEntitlementResult> queryEntitlement() async =>
      const StoreUnavailable();
}
