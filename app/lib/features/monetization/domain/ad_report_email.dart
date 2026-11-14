/// "Báo cáo" on an ad (T42.1 §3.6, D5): an email like the feedback of
/// T28.4, built from its public helpers (T28.4 behaviour unchanged).
///
/// PRIVACY (T28.4 D6): no field may hold a location, a destination name or
/// trip data. T42.3 adds the `responseId` of a network ad.
library;

import 'package:meta/meta.dart';
import 'package:napstop/features/feedback/domain/feedback_email.dart';
import 'package:napstop/features/monetization/domain/ads_config.dart';

enum AdKind { house, network }

/// Localised texts (from ARB).
@immutable
final class AdReportCopy {
  const new({
    required this.subjectWord,
    required this.prompt,
    required this.diagHeader,
  });

  /// "Báo cáo quảng cáo" / "Ad report".
  final String subjectWord;

  /// First line of the body (`adReportPrompt`).
  final String prompt;

  /// Header of the diagnostics block (`feedbackDiagHeader`).
  final String diagHeader;
}

/// `[NapStop] Báo cáo quảng cáo — 0.1.0 (1)` (without version: no ` — …`).
String adReportSubject(AdReportCopy copy, FeedbackDiagnostics d) =>
    feedbackSubject(
      FeedbackCopy(
        subjectWord: copy.subjectWord,
        prompt: copy.prompt,
        diagHeader: copy.diagHeader,
      ),
      d,
    );

/// prompt, 4 empty lines, [kFeedbackSeparator], diagHeader,
/// [diagnosticsLines], `Ad: <slot.name>, <kind.name>`; CRLF.
String adReportBody(
  AdReportCopy copy,
  FeedbackDiagnostics d, {
  required AdSlotId slot,
  required AdKind kind,
}) => [
  copy.prompt,
  '',
  '',
  '',
  '',
  kFeedbackSeparator,
  copy.diagHeader,
  ...diagnosticsLines(d),
  'Ad: ${slot.name}, ${kind.name}',
].join('\r\n');
