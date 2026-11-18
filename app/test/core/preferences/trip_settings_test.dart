// T46-U01..U03: Smart minutes in TripSettings.
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/core/bridge/core_api.g.dart';
import 'package:napstop/core/preferences/trip_settings.dart';
import 'package:napstop/core/trip/domain/trip_draft.dart';

void main() {
  test('T46-U01 normalizeSmartTargetMin: nearest chip', () {
    const cases = {
      5: 5,
      10: 10,
      15: 15,
      0: 5,
      -3: 5,
      7: 5,
      8: 10,
      12: 10,
      13: 15,
      600: 15,
    };
    for (final MapEntry(:key, :value) in cases.entries) {
      expect(normalizeSmartTargetMin(key), value, reason: '$key');
    }
    expect(kSmartTargetChipsMin, [5, 10, 15]);
    expect(kDefaultSmartTargetMin, 5);
  });

  test('T46-U02 defaults, normalized, copyWith, equality', () {
    const d = TripSettings.defaults;
    expect(d.smartTargetMin, 5);
    expect(d.normalized().smartTargetMin, 5);
    final ten = d.copyWith(smartTargetMin: 10);
    expect(ten.smartTargetMin, 10);
    expect(ten.copyWith(smartTargetMin: 5), d);
    expect(ten == d, isFalse);
    expect(ten.hashCode == d.hashCode, isFalse);
    expect(d.copyWith(smartTargetMin: 12).normalized().smartTargetMin, 10);
    expect(ten.toString(), endsWith(', 10m)'));
  });

  test('T46-U03 withChoice keeps the Smart minutes', () {
    final s = TripSettings.defaults.copyWith(smartTargetMin: 15);
    final r = s.withChoice(
      const TripAlarmChoice(
        mode: AlarmModeMsg.time,
        timeThresholdMin: 10,
        preAlertEnabled: true,
      ),
    );
    expect(r.mode, AlarmModeMsg.time);
    expect(r.timeThresholdMin, 10);
    expect(r.smartTargetMin, 15);
  });
}
