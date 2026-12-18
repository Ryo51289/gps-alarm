// Trip and favorite route ids (T25; moved here in T47 so lib/core does not
// import lib/features).
import 'dart:math';

/// Random UUID v4, lower case, 36 characters (matches T14 V1).
String newTripId([Random? rnd]) {
  final r = rnd ?? Random.secure();
  final bytes = List<int>.generate(16, (_) => r.nextInt(256));
  bytes[6] = (bytes[6] & 0x0F) | 0x40;
  bytes[8] = (bytes[8] & 0x3F) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
