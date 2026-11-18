// T46-U07..U12: engineParamsJsonForTrip (T46 §3.1).
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/core/bridge/core_api.g.dart';
import 'package:napstop/core/preferences/alarm_preferences.dart';
import 'package:napstop/core/preferences/trip_settings.dart';
import 'package:napstop/core/telemetry/remote_config/engine_params_override.dart';
import 'package:napstop/core/trip/domain/trip_destination.dart';
import 'package:napstop/core/trip/domain/trip_draft.dart';
import 'package:napstop/features/alarm_settings/domain/alarm_settings_params.dart';
import 'package:napstop/features/alarm_settings/domain/smart_target.dart';
import 'package:napstop/features/alarm_settings/domain/trip_config_builder.dart';

import '../../../helpers/trip_fixtures.dart';

String? _smart(int minutes, String? rc) => engineParamsJsonForTrip(
  mode: AlarmModeMsg.smart,
  smartTargetMin: minutes,
  overrideJson: rc,
);

void main() {
  test('T46-U07 distance and time: override verbatim', () {
    const rc = '{"a":1}';
    for (final mode in [AlarmModeMsg.distance, AlarmModeMsg.time]) {
      expect(
        engineParamsJsonForTrip(
          mode: mode,
          smartTargetMin: 15,
          overrideJson: rc,
        ),
        same(rc),
      );
      expect(
        engineParamsJsonForTrip(
          mode: mode,
          smartTargetMin: 15,
          overrideJson: null,
        ),
        isNull,
      );
    }
  });

  test('T46-U08 smart without a usable override: only the minutes', () {
    for (final rc in [null, '   ', '{}', '{ \n}']) {
      expect(_smart(5, rc), '{"smartTargetS":300}', reason: '$rc');
    }
  });

  test('T46-U09 smart 10 appended as the last member', () {
    expect(
      _smart(10, '{"preAlertLeadS":2400}'),
      '{"preAlertLeadS":2400,"smartTargetS":600}',
    );
  });

  test('T46-U10 head kept byte for byte; the appended value wins', () {
    const rc = '{"smartTargetS":1200, "x":[1,{"y":2}] }\n';
    final out = _smart(15, rc)!;
    const head = '{"smartTargetS":1200, "x":[1,{"y":2}] ';
    expect(out, '$head,"smartTargetS":900}');
    expect(out.startsWith(head), isTrue);
    expect(AlarmSettingsParams.fromOverrideJson(out).smartTargetS, 900);
  });

  test('T46-U11 length limit 16 384 (V11)', () {
    // '{"a":"' + x * n + '"}' is n + 8 long; the appended part is 19 units.
    String rcOf(int length) => '{"a":"${'x' * (length - 8)}"}';
    final fits = rcOf(16365);
    final tooLong = rcOf(16366);
    expect(fits.length, 16365);
    final merged = _smart(5, fits)!;
    expect(merged.length, kEngineParamsMaxChars);
    expect(merged, endsWith(',"smartTargetS":300}'));
    expect(_smart(5, tooLong), '{"smartTargetS":300}');

    const draft = TripDraft(
      destination: kGaDongHoi,
      source: DestinationSource.station,
    );
    for (final rc in [fits, tooLong]) {
      final c = buildTripConfig(
        tripId: 'trip-1',
        draft: draft,
        settings: TripSettings.defaults,
        prefs: AlarmPreferences.defaults,
        engineParamsJson: rc,
      );
      expect(
        validateTripConfig(c, kGaDongHoi.lat, kGaDongHoi.lng, null),
        isNull,
      );
    }
  });

  test('T46-U12 smart, override not a JSON object: only the minutes', () {
    for (final rc in ['[1]', '{bad', '"s"', '1']) {
      expect(_smart(15, rc), '{"smartTargetS":900}', reason: rc);
    }
  });

  test('smart minutes are normalized to a chip', () {
    expect(_smart(12, null), '{"smartTargetS":600}');
    expect(_smart(0, null), '{"smartTargetS":300}');
  });
}
