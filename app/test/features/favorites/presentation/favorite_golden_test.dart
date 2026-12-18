// T47 FG01: screen 1 route rows on, starting, database error and the R4
// banner, light and dark (FlutterTest font, 390 px, dpr 1).
// Update with: flutter test --update-goldens --tags golden
@Tags(['golden'])
library;

import 'dart:async';

import 'package:drift/drift.dart' show LazyDatabase;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/core/db/app_database.dart';
import 'package:napstop/core/design/design.dart';
import 'package:napstop/core/trip/trip_providers.dart';
import 'package:napstop/features/favorites/presentation/favorite_switch_controller.dart';

import '../../../helpers/app_harness.dart';
import '../../../helpers/fake_core_bridge.dart';
import '../../../helpers/golden_harness.dart';
import '../../../helpers/trip_fixtures.dart';

Future<void> _seedOn(ProviderContainer c) async {
  await seedW01(c);
  await c
      .read(tripsRepositoryProvider)
      .insertStarted(sampleRecord(id: 'trip-1', destination: kHomeAddress));
}

void main() {
  for (final theme in [NapThemeKind.light, NapThemeKind.dark]) {
    final suffix = theme.name;

    testWidgets('golden fav_on_$suffix', (tester) async {
      await pumpAppHarness(
        tester,
        theme: theme,
        fontFamily: kGoldenFontFamily,
        bridge: FakeCoreBridge(
          active: activeTrip(destinationName: kHomeAddress.name),
        ),
        seed: _seedOn,
      );
      await expectLater(
        find.byKey(kAppHarnessBoundaryKey),
        matchesGoldenFile('goldens/fav_on_$suffix.png'),
      );
    });

    testWidgets('golden fav_starting_$suffix', (tester) async {
      final bridge = FakeCoreBridge()..startTripGate = Completer<void>();
      await pumpAppHarness(
        tester,
        theme: theme,
        fontFamily: kGoldenFontFamily,
        bridge: bridge,
        seed: seedW01,
      );
      await tester.tap(find.text('Nhà'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await expectLater(
        find.byKey(kAppHarnessBoundaryKey),
        matchesGoldenFile('goldens/fav_starting_$suffix.png'),
      );
      bridge.startTripGate!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('golden fav_db_error_$suffix', (tester) async {
      await pumpAppHarness(
        tester,
        theme: theme,
        fontFamily: kGoldenFontFamily,
        db: AppDatabase(
          LazyDatabase(() async => throw StateError('disk full')),
        ),
      );
      await expectLater(
        find.byKey(kAppHarnessBoundaryKey),
        matchesGoldenFile('goldens/fav_db_error_$suffix.png'),
      );
    });

    testWidgets('golden fav_switch_failed_$suffix', (tester) async {
      final h = await pumpAppHarness(
        tester,
        theme: theme,
        fontFamily: kGoldenFontFamily,
        seed: seedW01,
      );
      final home =
          (await h.read(favoriteRoutesRepositoryProvider).getAll()).first;
      h
          .read(switchFailureProvider.notifier)
          .set(
            SwitchFailureInfo(
              home.id,
              SwitchFailureKind.newNotStarted,
              'trip-1',
            ),
          );
      await tester.pumpAndSettle();
      await expectLater(
        find.byKey(kAppHarnessBoundaryKey),
        matchesGoldenFile('goldens/fav_switch_failed_$suffix.png'),
      );
    });
  }
}
