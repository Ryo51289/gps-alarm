// T42.1 U17: the ad report email (reuses T28.4 builders).
import 'package:flutter_test/flutter_test.dart';
import 'package:napstop/app/flavor.dart';
import 'package:napstop/core/bridge/core_bridge.dart';
import 'package:napstop/core/preferences/display_preferences.dart';
import 'package:napstop/features/feedback/domain/feedback_email.dart';
import 'package:napstop/features/monetization/domain/ad_report_email.dart';
import 'package:napstop/features/monetization/domain/ads_config.dart';

import '../../../helpers/fake_core_bridge.dart';

const AdReportCopy _vi = AdReportCopy(
  subjectWord: 'Báo cáo quảng cáo',
  prompt: 'Quảng cáo nào không phù hợp? Mô tả nội dung và lúc bạn thấy nó:',
  diagHeader: 'Thông tin máy để tìm lỗi.',
);

FeedbackDiagnostics _diag({String? version = '0.1.0'}) => FeedbackDiagnostics(
  appVersion: version,
  appBuild: '1',
  flavor: AppFlavor.dev,
  device: DeviceInfoMsg(
    platform: PlatformMsg.android,
    manufacturer: 'Google',
    brand: 'google',
    model: 'Pixel 8',
    osVersion: '15',
    androidSdkInt: 35,
  ),
  permissions: androidPermissions(),
  appLanguage: AppLanguage.vi,
  deviceLocale: 'vi-VN',
  paramsId: 'default',
);

void main() {
  test('U17 subject', () {
    expect(
      adReportSubject(_vi, _diag()),
      '[NapStop] Báo cáo quảng cáo — 0.1.0 (1)',
    );
    expect(
      adReportSubject(_vi, _diag(version: null)),
      '[NapStop] Báo cáo quảng cáo',
    );
  });

  test('U17 body: exact lines, CRLF, no location field', () {
    final d = _diag();
    final body = adReportBody(_vi, d, slot: AdSlotId.home, kind: AdKind.house);
    expect(body.split('\r\n'), [
      _vi.prompt,
      '',
      '',
      '',
      '',
      kFeedbackSeparator,
      _vi.diagHeader,
      ...diagnosticsLines(d),
      'Ad: home, house',
    ]);
    expect(body.replaceAll('\r\n', ''), isNot(contains('\n')));
    // Only the T28.4 labels + "Ad:" (no location/destination/trip line).
    final labels = [
      for (final line in diagnosticsLines(d)) line.split(':').first,
    ];
    expect(labels, [
      'App',
      'OS',
      'Device',
      'Language',
      'Permissions',
      'Engine',
    ]);
    expect(
      adReportBody(_vi, d, slot: AdSlotId.history, kind: AdKind.network),
      endsWith('Ad: history, network'),
    );
  });

  test('U17 mailto keeps %20', () {
    final d = _diag();
    final uri = feedbackMailtoUri(
      to: kFeedbackEmail,
      subject: adReportSubject(_vi, d),
      body: adReportBody(_vi, d, slot: AdSlotId.home, kind: AdKind.house),
    );
    final s = uri.toString();
    expect(s, startsWith('mailto:giftff02@gmail.com?subject=%5BNapStop%5D%20'));
    expect(s, contains('Ad%3A%20home%2C%20house'));
    expect(s, isNot(contains('+')));
  });
}
