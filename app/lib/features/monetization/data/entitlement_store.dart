import 'package:napstop/core/storage/key_value_store.dart';
import 'package:napstop/features/monetization/domain/entitlement.dart';

/// Local cache of the Pro entitlement (T42.1 D8), key [kProEntitlementKey].
final class EntitlementStore {
  new(this._kv);

  final KeyValueStore _kv;

  /// Any read error or malformed value → null (no cache).
  Future<CachedPro?> read() async {
    try {
      return decodeCachedPro(await _kv.getString(kProEntitlementKey));
    } on Object {
      return null;
    }
  }

  /// Errors propagate.
  Future<void> write(CachedPro c) =>
      _kv.setString(kProEntitlementKey, encodeCachedPro(c));
}
