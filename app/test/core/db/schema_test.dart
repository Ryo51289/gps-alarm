// R01: schema (T22 §5.2; v2 since T47 §6) and its committed snapshots.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/core/db/app_database.dart';

import '../../helpers/app_harness.dart';

Future<Map<String, (String, bool, bool)>> _columns(
  AppDatabase db,
  String table,
) async {
  final rows = await db.customSelect('PRAGMA table_info($table)').get();
  return {
    for (final r in rows)
      r.read<String>('name'): (
        r.read<String>('type'),
        r.read<int>('notnull') == 0,
        r.read<int>('pk') > 0,
      ),
  };
}

void main() {
  late AppDatabase db;

  setUp(() => db = memoryDatabase());
  tearDown(() => db.close());

  test('R01 trips columns, types, nullability, primary key', () async {
    expect(db.schemaVersion, 2);
    // (type, nullable, primary key)
    expect(await _columns(db, 'trips'), {
      'id': ('TEXT', false, true),
      'destination_name': ('TEXT', false, false),
      'destination_detail': ('TEXT', true, false),
      'destination_kind': ('TEXT', false, false),
      'dest_lat': ('REAL', false, false),
      'dest_lng': ('REAL', false, false),
      'dest_source': ('TEXT', false, false),
      'mode': ('TEXT', false, false),
      'distance_threshold_m': ('INTEGER', true, false),
      'time_threshold_min': ('INTEGER', true, false),
      'pre_alert_enabled': ('INTEGER', false, false),
      'vehicle_hint': ('TEXT', false, false),
      'simulated': ('INTEGER', false, false),
      'started_at': ('INTEGER', false, false),
      'ended_at': ('INTEGER', true, false),
      'result': ('TEXT', true, false),
      'end_reason': ('TEXT', true, false),
      'alarm_at': ('INTEGER', true, false),
      'alarm_reason': ('TEXT', true, false),
      'dismissed_at': ('INTEGER', true, false),
      'snooze_count': ('INTEGER', false, false),
      'travelled_m': ('INTEGER', true, false),
      'vehicle_guess': ('TEXT', true, false),
    });
  });

  test('T47 favorite_routes columns, no saved_places', () async {
    expect(await _columns(db, 'favorite_routes'), {
      'id': ('TEXT', false, true),
      'position': ('INTEGER', false, false),
      'label': ('TEXT', true, false),
      'icon': ('TEXT', false, false),
      'dest_name': ('TEXT', false, false),
      'dest_detail': ('TEXT', true, false),
      'dest_kind': ('TEXT', false, false),
      'dest_lat': ('REAL', false, false),
      'dest_lng': ('REAL', false, false),
      'vehicle_hint': ('TEXT', true, false),
      'mode': ('TEXT', true, false),
      'distance_threshold_m': ('INTEGER', true, false),
      'time_threshold_min': ('INTEGER', true, false),
      'smart_target_min': ('INTEGER', true, false),
      'pre_alert_enabled': ('INTEGER', true, false),
      'alarm_style': ('TEXT', true, false),
      'dismiss_method': ('TEXT', true, false),
      'created_at': ('INTEGER', false, false),
      'updated_at': ('INTEGER', false, false),
      'last_used_at': ('INTEGER', true, false),
    });
    expect(await _columns(db, 'saved_places'), isEmpty);
  });

  test('R01 index on trips.started_at', () async {
    final indexes = await db.customSelect('PRAGMA index_list(trips)').get();
    expect(
      indexes.map((r) => r.read<String>('name')),
      contains('trips_started_at'),
    );
    final info = await db
        .customSelect('PRAGMA index_info(trips_started_at)')
        .get();
    expect(info.map((r) => r.read<String>('name')), ['started_at']);
  });

  test('R01 drift_schema_v1.json is committed with both v1 tables', () {
    final text = File('drift_schemas/app/drift_schema_v1.json')
        .readAsStringSync();
    expect(jsonDecode(text) as Map<String, dynamic>, isNotEmpty);
    expect(text, contains('"trips"'));
    expect(text, contains('"saved_places"'));
    expect(text, contains('"simulated"'));
    expect(text, contains('"result"'));
  });

  test('T47 drift_schema_v2.json is committed: trips + favorite_routes', () {
    final text = File('drift_schemas/app/drift_schema_v2.json')
        .readAsStringSync();
    expect(jsonDecode(text) as Map<String, dynamic>, isNotEmpty);
    expect(text, contains('"trips"'));
    expect(text, contains('"favorite_routes"'));
    expect(text, isNot(contains('"saved_places"')));
    expect(
      Directory('drift_schemas/app')
          .listSync()
          .map((e) => e.uri.pathSegments.last)
          .where((n) => n.startsWith('drift_schema_v'))
          .toSet(),
      {'drift_schema_v1.json', 'drift_schema_v2.json'},
    );
  });
}
