// T46 (tester): engineParamsJsonForTrip beyond T46-U07..U12. Seeded fuzz of
// Remote Config strings (valid objects with duplicate / escaped keys, odd
// whitespace, garbage): a Smart trip must always carry a JSON object that the
// engine parses to exactly the chosen minutes, the Remote Config part byte for
// byte; distance / time trips must get the Remote Config string unchanged.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/core/bridge/core_api.g.dart';
import 'package:napstop/core/preferences/alarm_preferences.dart';
import 'package:napstop/core/preferences/trip_settings.dart';
import 'package:napstop/core/telemetry/remote_config/engine_params_override.dart';
import 'package:napstop/core/telemetry/remote_config/strict_json.dart';
import 'package:napstop/core/trip/domain/trip_destination.dart';
import 'package:napstop/core/trip/domain/trip_draft.dart';
import 'package:napstop/features/alarm_settings/domain/alarm_settings_params.dart';
import 'package:napstop/features/alarm_settings/domain/smart_target.dart';
import 'package:napstop/features/alarm_settings/domain/trip_config_builder.dart';

import '../../../helpers/trip_fixtures.dart';

const _ws = [' ', '\t', '\n', '\r', ''];
// A backslash, so the escaped key survives any tooling.
final _bs = String.fromCharCode(0x5C);
final _keys = [
  'smartTargetS',
  'smart${_bs}u0054argetS', // escaped T
  'preAlertLeadS',
  'snoozeS',
  'x',
  '',
  r'a\"}',
];

String _pad(Random r) =>
    List.generate(r.nextInt(3), (_) => _ws[r.nextInt(_ws.length)]).join();

String _value(Random r, int depth) {
  switch (r.nextInt(depth > 3 ? 5 : 7)) {
    case 0:
      return '${r.nextInt(3000) - 500}';
    case 1:
      return '${r.nextInt(2000)}.5';
    case 2:
      return r'"s}\"\\ ,"';
    case 3:
      return r.nextBool() ? 'true' : 'null';
    case 4:
      return '1e3';
    case 5:
      final items = List.generate(r.nextInt(3), (_) => _value(r, depth + 1));
      return '[${items.join(',')}]';
    default:
      return _object(r, depth + 1, r.nextInt(3));
  }
}

String _object(Random r, int depth, int members) {
  final m = List.generate(
    members,
    (_) =>
        '${_pad(r)}"${_keys[r.nextInt(_keys.length)]}"${_pad(r)}:'
        '${_pad(r)}${_value(r, depth)}${_pad(r)}',
  );
  return '{${m.join(',')}${_pad(r)}}';
}

String _garbage(Random r) {
  const alphabet = '{}[]",: \t\n1a\\-.e';
  return List.generate(
    r.nextInt(12),
    (_) => alphabet[r.nextInt(alphabet.length)],
  ).join();
}

String? _smart(int minutes, String? rc) => engineParamsJsonForTrip(
  mode: AlarmModeMsg.smart,
  smartTargetMin: minutes,
  overrideJson: rc,
);

Map<String, Object?> _withoutTarget(Map<String, Object?> m) =>
    Map.of(m)..remove('smartTargetS');

void main() {
  test('T46-F1 fuzz 4000 seeded Remote Config strings: smart always parses '
      'to the chosen minutes, RC keys kept, head byte for byte', () {
    final r = Random(46);
    var merged = 0;
    for (var i = 0; i < 4000; i++) {
      final String rc;
      if (i % 5 == 4) {
        rc = _garbage(r);
      } else {
        rc = '${_pad(r)}${_object(r, 1, r.nextInt(5))}${_pad(r)}';
      }
      final m = kSmartTargetChipsMin[i % 3];
      final out = _smart(m, rc)!;
      final reason = 'rc=${rc.replaceAll('\n', r'\n')} m=$m out=$out';
      expect(out.length, lessThanOrEqualTo(kEngineParamsMaxChars));
      final tree = parseStrictJson(out);
      expect(tree, isA<Map<String, Object?>>(), reason: reason);
      expect(
        (tree! as Map)['smartTargetS'],
        JsonNumberLexeme('${m * 60}'),
        reason: reason,
      );
      expect(
        AlarmSettingsParams.fromOverrideJson(out).smartTargetS,
        m * 60,
        reason: reason,
      );
      Object? rcTree;
      try {
        rcTree = parseStrictJson(rc);
      } on FormatException {
        rcTree = null;
      }
      if (rcTree is Map<String, Object?> && rcTree.isNotEmpty) {
        merged++;
        expect(
          _withoutTarget(tree as Map<String, Object?>),
          _withoutTarget(rcTree),
          reason: reason,
        );
        final head = rc.trimRight();
        expect(
          out,
          '${head.substring(0, head.length - 1)},"smartTargetS":${m * 60}}',
          reason: reason,
        );
      } else {
        expect(out, '{"smartTargetS":${m * 60}}', reason: reason);
      }
      // Distance / time: never touched.
      for (final mode in [AlarmModeMsg.distance, AlarmModeMsg.time]) {
        expect(
          engineParamsJsonForTrip(
            mode: mode,
            smartTargetMin: m,
            overrideJson: rc,
          ),
          same(rc),
        );
      }
    }
    // The generator really exercises the merge path.
    expect(merged, greaterThan(2000));
  });

  test('T46-F2 Remote Config smartTargetS (valid, out of range, wrong type, '
      'escaped key) never beats the chip', () {
    final rcs = [
      '{"smartTargetS":1200}',
      '{"smartTargetS":300}',
      '{"smartTargetS":5000}',
      '{"smartTargetS":"900"}',
      '{"smartTargetS":null}',
      '{"smart${_bs}u0054argetS":1200}', // escaped T
      '{"smartTargetS":1200,"smartTargetS":1200}',
    ];
    for (final rc in rcs) {
      for (final m in kSmartTargetChipsMin) {
        final out = _smart(m, rc)!;
        expect(out, endsWith(',"smartTargetS":${m * 60}}'), reason: rc);
        expect(
          AlarmSettingsParams.fromOverrideJson(out).smartTargetS,
          m * 60,
          reason: '$rc, $m',
        );
      }
    }
  });

  test('T46-F3 buildTripConfig: time mode with RC smartTargetS is byte '
      'identical; smart 15 with RC carries 900 and the other RC keys', () {
    const draft = TripDraft(
      destination: kGaDongHoi,
      source: DestinationSource.station,
    );
    const rc = '{"preAlertLeadS":2400, "smartTargetS":1200 }\n';
    TripConfigMsg build(TripSettings s) => buildTripConfig(
      tripId: 'trip-1',
      draft: draft,
      settings: s,
      prefs: AlarmPreferences.defaults,
      engineParamsJson: rc,
    );
    final s15 = TripSettings.defaults.copyWith(smartTargetMin: 15);
    for (final mode in [AlarmModeMsg.time, AlarmModeMsg.distance]) {
      expect(build(s15.copyWith(mode: mode)).engineParamsJson, same(rc));
    }
    final smart = build(s15).engineParamsJson!;
    expect(
      smart,
      '{"preAlertLeadS":2400, "smartTargetS":1200 ,"smartTargetS":900}',
    );
    final p = AlarmSettingsParams.fromOverrideJson(smart);
    expect(p.smartTargetS, 900);
    expect(validateTripConfig(build(s15), 17.4, 106.6, null), isNull);
  });

  test('T46-F4 un-normalized minutes from a stale caller still map to a chip '
      '(never 0, never above 1200)', () {
    for (final (m, s) in [
      (-100, 300),
      (1, 300),
      (7, 300),
      (8, 600),
      (13, 900),
      (20, 900),
      (1 << 40, 900),
    ]) {
      expect(_smart(m, null), '{"smartTargetS":$s}', reason: '$m');
    }
  });
}
