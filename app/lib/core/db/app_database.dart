// PRIVACY: generated row classes (TripRow, FavoriteRouteRow) print every
// column in toString(), coordinates included. Only lib/core/db and
// lib/core/trip/data may use them; never log them.
import 'package:drift/drift.dart';
import 'package:meta/meta.dart';
import 'package:napstop/core/bridge/core_api.g.dart';
import 'package:napstop/core/db/app_database.steps.dart';
import 'package:napstop/core/db/connection.dart';
import 'package:napstop/core/db/converters.dart';
import 'package:napstop/core/db/tables.dart';
import 'package:napstop/core/trip/domain/favorite_route.dart';
import 'package:napstop/core/trip/domain/trip_destination.dart';
import 'package:napstop/core/trip/domain/trip_record.dart';

part 'app_database.g.dart';

/// Steps of the v1 → v2 migration (T47 §6), for [AppDatabase.migrationHook].
enum MigrationStep { createFavoriteRoutes, copySavedPlaces, dropSavedPlaces }

/// The app database (schema v2: T22 §5, T47 §6).
///
/// Changing the schema: edit the tables, bump [schemaVersion], run
/// `dart run drift_dev make-migrations`, write `onUpgrade: stepByStep(...)`
/// with the generated steps, commit the schema snapshot, steps and tests.
@DriftDatabase(tables: [Trips, FavoriteRoutes])
class AppDatabase extends _$AppDatabase {
  /// Defaults to the on-device file; tests pass `NativeDatabase.memory()`.
  new([QueryExecutor? executor, this.migrationHook])
    : super(executor ?? openAppDatabase());

  /// Tests only: called before each migration step (fault injection, FM04).
  @visibleForTesting
  final Future<void> Function(MigrationStep step)? migrationHook;

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: stepByStep(
      // drift does not wrap onUpgrade in a transaction: one step fails →
      // everything rolls back and the file stays at v1 (T47 R1).
      from1To2: (m, schema) => transaction(() async {
        await migrationHook?.call(MigrationStep.createFavoriteRoutes);
        await m.createTable(schema.favoriteRoutes);
        await m.createIndex(schema.favoriteRoutesPosition);
        await migrationHook?.call(MigrationStep.copySavedPlaces);
        await _copySavedPlaces();
        await migrationHook?.call(MigrationStep.dropSavedPlaces);
        await m.deleteTable('saved_places');
      }),
    ),
  );

  /// T47 D3: every v1 saved place becomes a route with the slot as icon, no
  /// label and the trip defaults (settings null); display order home →
  /// hometown → work, renumbered densely from 0. Slots with the same
  /// [destinationKey] (D10) merge into one route: the first of home → work
  /// → hometown is kept (orchestrator, review T47.1 #5), the others dropped.
  Future<void> _copySavedPlaces() async {
    final places = await customSelect(
      'SELECT slot, name, lat, lng FROM saved_places',
    ).get();
    int rank(String slot) => switch (slot) {
      'home' => 0,
      'work' => 1,
      'hometown' => 2,
      _ => 3,
    };
    final ordered = [...places]
      ..sort(
        (a, b) => rank(a.read<String>('slot')) - rank(b.read<String>('slot')),
      );
    final seen = <(String, int, int)>{};
    final dropped = <String>[];
    for (final p in ordered) {
      final lat = p.read<double?>('lat');
      final lng = p.read<double?>('lng');
      // A broken v1 row (±∞; NaN reads back as NULL in SQLite) cannot be
      // rounded: it keeps its own key, is copied as is and never merged
      // (review T47.1 #10); reading it later reports a load error, as in v1.
      if (lat == null || lng == null || !lat.isFinite || !lng.isFinite) {
        continue;
      }
      final key = destinationKeyOf(p.read<String>('name'), lat, lng);
      if (!seen.add(key)) {
        dropped.add(p.read<String>('slot'));
      }
    }
    await customStatement('''
INSERT INTO favorite_routes (id, position, label, icon, dest_name,
  dest_detail, dest_kind, dest_lat, dest_lng, vehicle_hint, mode,
  distance_threshold_m, time_threshold_min, smart_target_min,
  pre_alert_enabled, alarm_style, dismiss_method, created_at, updated_at,
  last_used_at)
SELECT 'slot-' || slot,
  CASE slot WHEN 'home' THEN 0 WHEN 'hometown' THEN 1 ELSE 2 END,
  NULL, slot, name, detail, kind, lat, lng, NULL, NULL, NULL, NULL, NULL,
  NULL, NULL, NULL, updated_at, updated_at, NULL
FROM saved_places''');
    for (final slot in dropped) {
      await customStatement('DELETE FROM favorite_routes WHERE id = ?', [
        'slot-$slot',
      ]);
    }
    await customStatement('''
UPDATE favorite_routes SET position = (
  SELECT COUNT(*) FROM favorite_routes AS f
  WHERE f.position < favorite_routes.position)''');
  }
}
