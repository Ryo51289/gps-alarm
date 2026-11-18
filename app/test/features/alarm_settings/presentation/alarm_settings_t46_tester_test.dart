// T46 (tester): screen 3 → TripConfigMsg sent to the native engine, beyond
// T46-W01..W09. What reaches the engine is what wakes the user, so every case
// checks the engineParamsJson of the startTrip call.
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/core/bridge/core_api.g.dart';
import 'package:napstop/core/preferences/preferences_repository.dart';
import 'package:napstop/core/telemetry/remote_config/engine_params_override.dart';
import 'package:napstop/core/trip/domain/trip_draft.dart';
import 'package:napstop/core/trip/domain/trip_record.dart';
import 'package:napstop/features/alarm_settings/domain/alarm_settings_params.dart';

import '../helpers/alarm_settings_harness.dart';

Future<void> _start(WidgetTester tester) =>
    tapVisible(tester, find.text('Bắt đầu theo dõi'));

String? _sentJson(AlarmSettingsHarness h) =>
    h.bridge.startTripCalls.single.config.engineParamsJson;

void _expectSelected(WidgetTester tester, String label, bool selected) =>
    expect(
      tester.getSemantics(chip(label)),
      isSemantics(label: label, isSelected: selected, isButton: true),
    );

void main() {
  testWidgets('T46-TW1 chip 15 with Remote Config preAlertLeadS + '
      'smartTargetS 1200: engine gets 900, the other key is kept', (
    tester,
  ) async {
    const rc = '{"preAlertLeadS":2400,"smartTargetS":1200}';
    final h = await pumpAlarmSettings(
      tester,
      params: const EngineParamsOverride(json: rc, id: 'abcd1234'),
    );
    await tapVisible(tester, chip('15 phút'));
    await _start(tester);
    final sent = _sentJson(h)!;
    expect(
      sent,
      '{"preAlertLeadS":2400,"smartTargetS":1200,"smartTargetS":900}',
    );
    final p = AlarmSettingsParams.fromOverrideJson(sent);
    expect(p.smartTargetS, 900);
    expect(p.preAlertLeadS, 2400);
  });

  testWidgets('T46-TW2 chip 15 then mode Thời gian: Remote Config sent '
      'byte for byte, no smart minutes appended', (tester) async {
    const rc = '{"smartTargetS":900, "snoozeS":120}\n';
    final h = await pumpAlarmSettings(
      tester,
      params: const EngineParamsOverride(json: rc, id: 'abcd1234'),
    );
    await tapVisible(tester, chip('15 phút'));
    await tapVisible(tester, find.text('Thời gian'));
    await _start(tester);
    final c = h.bridge.startTripCalls.single.config;
    expect(c.mode, AlarmModeMsg.time);
    expect(c.engineParamsJson, same(rc));
  });

  testWidgets('T46-TW3 stored default 15, nothing touched: engine gets 900', (
    tester,
  ) async {
    final h = await pumpAlarmSettings(
      tester,
      prefs: {PreferenceKeys.tripSmartMin: 15},
    );
    _expectSelected(tester, '15 phút', true);
    await _start(tester);
    expect(_sentJson(h), '{"smartTargetS":900}');
  });

  testWidgets('T46-TW4 restart of a smart trip with stored default 10: '
      'engine gets 600', (tester) async {
    final h = await pumpAlarmSettings(
      tester,
      prefs: {PreferenceKeys.tripSmartMin: 10},
      extra: TripDraft.fromRecord(
        TripRecord.started(
          id: 'old',
          draft: kDraftTrain,
          alarm: const TripAlarmChoice(
            mode: AlarmModeMsg.smart,
            distanceThresholdM: 1000,
            timeThresholdMin: 15,
            preAlertEnabled: true,
          ),
          startedAtMs: 1,
        ),
      ),
    );
    await _start(tester);
    expect(_sentJson(h), '{"smartTargetS":600}');
  });

  testWidgets('T46-TW5 Remote Config invalid: chip 10 still reaches the '
      'engine', (tester) async {
    final h = await pumpAlarmSettings(
      tester,
      params: EngineParamsOverride.invalid,
    );
    await tapVisible(tester, chip('10 phút'));
    await _start(tester);
    expect(_sentJson(h), '{"smartTargetS":600}');
  });

  testWidgets('T46-TW6 tapping the selected chip keeps it; 15 → 5 → start '
      'sends 300', (tester) async {
    final h = await pumpAlarmSettings(tester);
    await tapVisible(tester, chip('5 phút'));
    _expectSelected(tester, '5 phút', true);
    await tapVisible(tester, chip('15 phút'));
    await tapVisible(tester, chip('5 phút'));
    _expectSelected(tester, '5 phút', true);
    _expectSelected(tester, '15 phút', false);
    expect(find.textContaining('khoảng 5 phút để tỉnh ngủ'), findsOneWidget);
    await _start(tester);
    expect(_sentJson(h), '{"smartTargetS":300}');
  });

  for (final (label, Object stored) in [
    ('string', '15'),
    ('double', 15.0),
    ('bool', true),
  ]) {
    testWidgets('T46-TW7 stored smartMin of the wrong type ($label): '
        '5 minutes, engine gets 300', (tester) async {
      final h = await pumpAlarmSettings(
        tester,
        prefs: {PreferenceKeys.tripSmartMin: stored},
      );
      _expectSelected(tester, '5 phút', true);
      await _start(tester);
      expect(_sentJson(h), '{"smartTargetS":300}');
    });
  }
}
