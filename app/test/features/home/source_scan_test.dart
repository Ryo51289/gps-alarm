// S01: no logging where coordinates live; generated row classes (whose
// toString prints coordinates) stay inside the data layer; screen 1 uses
// NapIcons only. T47: the same for lib/features/favorites; FT02: only the
// favorite switch and screen 3 start a trip.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

List<File> _dartFiles(String dir) =>
    Directory(dir)
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();

String _norm(File f) => f.path.replaceAll(r'\', '/');

void main() {
  final scanned = [
    for (final d in [
      'lib/core/db',
      'lib/core/trip',
      'lib/core/device',
      'lib/core/format',
      'lib/core/diagnostics',
      'lib/features/home',
      'lib/features/favorites',
      'lib/features/onboarding',
      'lib/app',
    ])
      ..._dartFiles(d),
  ];

  test('S01 files exist', () {
    expect(scanned.length, greaterThanOrEqualTo(25));
  });

  test('S01 no logging', () {
    final forbidden = <String, RegExp>{
      'print(': RegExp(r'\bprint\('),
      'debugPrint(': RegExp(r'\bdebugPrint\('),
      'log(': RegExp(r'\blog\('),
      'dart:developer': RegExp('dart:developer'),
    };
    for (final f in scanned) {
      final text = f.readAsStringSync();
      for (final MapEntry(key: label, value: re) in forbidden.entries) {
        expect(re.hasMatch(text), isFalse, reason: '$label in ${_norm(f)}');
      }
    }
  });

  test(
    'S01 TripRow/FavoriteRouteRow only in lib/core/db and core/trip/data',
    () {
      final row = RegExp(r'\b(TripRow|FavoriteRouteRow)\b');
      for (final f in _dartFiles('lib')) {
        final path = _norm(f);
        if (path.contains('lib/core/db/') ||
            path.contains('lib/core/trip/data/')) {
          continue;
        }
        expect(row.hasMatch(f.readAsStringSync()), isFalse, reason: path);
      }
    },
  );

  test('S01 screen 1 uses NapIcons, never Icons.*', () {
    final icons = RegExp(r'\bIcons\.');
    for (final f in [
      ..._dartFiles('lib/features/home'),
      ..._dartFiles('lib/features/favorites'),
    ]) {
      expect(icons.hasMatch(f.readAsStringSync()), isFalse, reason: _norm(f));
    }
  });

  test('domain layers do not import Flutter', () {
    for (final f in [
      ..._dartFiles('lib/core/trip/domain'),
      ..._dartFiles('lib/features/home/domain'),
      ..._dartFiles('lib/features/favorites/domain'),
      ..._dartFiles('lib/features/onboarding/domain'),
      File('lib/core/format/distance_format.dart'),
    ]) {
      expect(
        f.readAsStringSync().contains('package:flutter/'),
        isFalse,
        reason: _norm(f),
      );
    }
  });

  test('FT02 only screen 3 and the favorite switch start a trip', () {
    // TripStarter.start: through tripStarterProvider (screen 3) or the
    // starter injected into FavoriteSwitch.
    final users = <String>{};
    final start = RegExp(r'(tripStarterProvider|_starter\.start\()');
    for (final f in _dartFiles('lib')) {
      final path = _norm(f);
      if (start.hasMatch(f.readAsStringSync())) {
        users.add(path.substring(path.indexOf('lib/')));
      }
    }
    expect(users, {
      'lib/features/alarm_settings/data/alarm_settings_providers.dart',
      'lib/features/alarm_settings/presentation/alarm_settings_screen.dart',
      'lib/features/favorites/data/favorite_providers.dart',
      'lib/features/favorites/domain/favorite_switch.dart',
    });
    // FavoriteSwitch.start: only the controller (a user tap).
    final switchStart = RegExp(r'_switch\.(start|switchTo)\(');
    final callers = [
      for (final f in _dartFiles('lib'))
        if (switchStart.hasMatch(f.readAsStringSync())) _norm(f),
    ];
    expect(callers, hasLength(1));
    expect(callers.single, endsWith('favorite_switch_controller.dart'));
    // No start from a lifecycle listener.
    for (final f in _dartFiles('lib/features/favorites')) {
      expect(
        f.readAsStringSync().contains('AppLifecycleState'),
        isFalse,
        reason: _norm(f),
      );
    }
  });
}
