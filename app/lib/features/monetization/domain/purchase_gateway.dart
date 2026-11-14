/// The store boundary of NapStop Pro (T42.1 §3.5). P0 has a fake and an
/// "unavailable" implementation; T42.2 adds the real one.
library;

import 'package:meta/meta.dart';
import 'package:napstop/features/monetization/domain/entitlement.dart';

@immutable
final class ProProduct {
  const new({
    required this.id,
    required this.displayPrice,
    required this.familyShareable,
  });

  /// [kProProductId].
  final String id;

  /// From the store, already formatted ('79.000 ₫'); never built by us.
  final String displayPrice;

  final bool familyShareable;

  @override
  bool operator ==(Object other) =>
      other is ProProduct &&
      other.id == id &&
      other.displayPrice == displayPrice &&
      other.familyShareable == familyShareable;

  @override
  int get hashCode => Object.hash(id, displayPrice, familyShareable);

  /// No price (privacy rule of §4: no price in toString).
  @override
  String toString() => 'ProProduct($id, familyShareable: $familyShareable)';
}

enum PurchaseOutcome {
  success,
  cancelled,
  pending,
  alreadyOwned,
  failed,
  unavailable,
}

enum RestoreOutcome { restored, nothingFound, failed }

abstract interface class PurchaseGateway {
  /// Null when the store or the product is not available. Never throws.
  Future<ProProduct?> loadProduct();

  /// Shows the store sheet. Never throws.
  Future<PurchaseOutcome> buyPro();

  /// User-initiated only (AppStore.sync shows a sign-in sheet, spike A5).
  /// Never throws.
  Future<RestoreOutcome> restore();

  /// No UI. Never throws; errors → StoreUnavailable.
  Future<StoreEntitlementResult> queryEntitlement();
}
