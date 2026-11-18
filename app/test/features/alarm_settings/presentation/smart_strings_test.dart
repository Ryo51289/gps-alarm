// T46-U17..U19: Smart minutes in the summary strings of screens 3, 4 and 12.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/core/preferences/trip_settings.dart';
import 'package:napstop/features/alarm_settings/domain/alarm_settings_params.dart';
import 'package:napstop/features/alarm_settings/presentation/alarm_settings_strings.dart';
import 'package:napstop/features/settings/presentation/settings_strings.dart';
import 'package:napstop/features/tracking/presentation/tracking_strings.dart';
import 'package:napstop/l10n/gen/app_localizations.dart';

import '../../../helpers/fake_core_bridge.dart';

void main() {
  final vi = lookupAppLocalizations(const Locale('vi'));
  final en = lookupAppLocalizations(const Locale('en'));
  final smart10 = TripSettings.defaults.copyWith(smartTargetMin: 10);

  test('T46-U17 tripDefaultsSummary smart: "Thông minh · 10 phút"', () {
    expect(vi.tripDefaultsSummary(smart10), 'Thông minh · 10 phút');
    expect(en.tripDefaultsSummary(smart10), 'Smart · 10 min');
  });

  test('T46-U18 summaryValue smart reads the chip, not the params', () {
    expect(
      vi.summaryValue(
        TripSettings.defaults.copyWith(smartTargetMin: 15),
        AlarmSettingsParams.fromOverrideJson('{"smartTargetS":600}'),
      ),
      'còn khoảng 15 phút (tự tính)',
    );
  });

  test('T46-U19 ruleValue of screen 4 reads the trip JSON', () {
    for (final (json, minutes) in [('{"smartTargetS":900}', 15), (null, 5)]) {
      final config = activeTrip().config..engineParamsJson = json;
      expect(
        vi.ruleValue(config, AlarmSettingsParams.fromOverrideJson(json)),
        'còn khoảng $minutes phút (tự tính)',
      );
    }
  });
}
