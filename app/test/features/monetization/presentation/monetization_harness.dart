// Overrides of the T42.1 widget tests (D1 on, ads config, fake store,
// trip state). Not a test file.
import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:napstop/core/bridge/core_api.g.dart';
import 'package:napstop/core/trip/trip_providers.dart';
import 'package:napstop/features/monetization/data/ad_network_port.dart';
import 'package:napstop/features/monetization/data/fake_purchase_gateway.dart';
import 'package:napstop/features/monetization/data/monetization_flags.dart';
import 'package:napstop/features/monetization/domain/ads_config.dart';
import 'package:napstop/features/monetization/domain/entitlement.dart';
import 'package:napstop/features/monetization/presentation/monetization_providers.dart';

/// House banner allowed everywhere after one completed trip.
const AdsConfig kHouseOn = AdsConfig(enabled: true);

/// Network (fake) + house.
const AdsConfig kNetworkOn = AdsConfig(enabled: true, network: true);

const ActiveTripSummary kRunningTrip = ActiveTripSummary(
  tripId: 'run',
  destinationName: 'Ga Đồng Hới',
  phase: TripPhaseMsg.tracking,
);

/// The running trip, driven by the test. Starts with "no trip".
class TripFeed {
  final StreamController<ActiveTripSummary?> controller =
      StreamController<ActiveTripSummary?>.broadcast();

  ActiveTripSummary? _last;

  Stream<ActiveTripSummary?> stream() async* {
    yield _last;
    yield* controller.stream;
  }

  void emit(ActiveTripSummary? trip) {
    _last = trip;
    controller.add(trip);
  }
}

/// D1 on and everything a house banner needs; change one input per test.
List<Override> monetizationOverrides({
  AdsConfig config = kHouseOn,
  FakePurchaseGateway? gateway,
  int? completedTrips = 1,
  TripFeed? trips,
  AdNetworkPort? network,
  bool monetization = true,
}) => [
  monetizationUiProvider.overrideWithValue(monetization),
  adsConfigProvider.overrideWithValue(config),
  purchaseGatewayProvider.overrideWithValue(gateway ?? FakePurchaseGateway()),
  proOverrideProvider.overrideWithValue(ProOverride.auto),
  completedTripCountProvider.overrideWith(
    (ref) => completedTrips == null
        ? const Stream<int>.empty()
        : Stream.value(completedTrips),
  ),
  activeTripProvider.overrideWith(
    (ref) => trips?.stream() ?? Stream<ActiveTripSummary?>.value(null),
  ),
  adNetworkPortProvider.overrideWithValue(network ?? NoAdNetwork()),
];
