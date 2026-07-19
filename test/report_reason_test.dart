import 'package:flutter_test/flutter_test.dart';
import 'package:resume_me/src/models/report_reason.dart';

void main() {
  test('report reasons expose stable database values and user labels', () {
    expect(ReportReason.values, hasLength(7));
    expect(ReportReason.notAResume.value, 'not_a_cv');
    expect(ReportReason.notAResume.label, 'Not a CV/résumé');
    expect(
      ReportReason.fromValue('malware_or_suspicious'),
      ReportReason.malwareOrSuspiciousFile,
    );
    expect(
      () => ReportReason.fromValue('invented_reason'),
      throwsFormatException,
    );
  });

  test('report submission JSON normalizes public username and details', () {
    final CvReportSubmission report = CvReportSubmission.fromJson(
      <String, dynamic>{
        'username': ' Nash-CV ',
        'reason': 'other',
        'details': '  Please review this file.  ',
      },
    );

    expect(report.username, 'nash-cv');
    expect(report.details, 'Please review this file.');
    expect(report.toJson(), <String, dynamic>{
      'username': 'nash-cv',
      'reason': 'other',
      'details': 'Please review this file.',
    });
  });
}
