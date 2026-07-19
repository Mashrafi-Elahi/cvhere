enum ReportReason {
  notAResume(
    value: 'not_a_cv',
    label: 'Not a CV/résumé',
  ),
  adultOrExplicitContent(
    value: 'adult_or_explicit',
    label: 'Adult or explicit content',
  ),
  malwareOrSuspiciousFile(
    value: 'malware_or_suspicious',
    label: 'Malware or suspicious file',
  ),
  impersonation(
    value: 'impersonation',
    label: 'Impersonation',
  ),
  harassmentOrHatefulContent(
    value: 'harassment_or_hateful',
    label: 'Harassment/hateful content',
  ),
  copyrightOrPrivacyIssue(
    value: 'copyright_or_privacy',
    label: 'Copyright/privacy issue',
  ),
  other(
    value: 'other',
    label: 'Other',
  );

  const ReportReason({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

  static ReportReason fromValue(String value) {
    for (final ReportReason reason in ReportReason.values) {
      if (reason.value == value) return reason;
    }
    throw FormatException('Unsupported report reason: $value');
  }
}

class CvReportSubmission {
  CvReportSubmission({
    required this.username,
    required this.reason,
    this.details,
  }) : assert(username.isNotEmpty);

  factory CvReportSubmission.fromJson(Map<String, dynamic> json) {
    final Object? username = json['username'];
    final Object? reason = json['reason'];
    final Object? details = json['details'];
    if (username is! String || username.trim().isEmpty) {
      throw const FormatException('Report username is required.');
    }
    if (reason is! String) {
      throw const FormatException('Report reason is required.');
    }
    if (details != null && details is! String) {
      throw const FormatException('Report details must be text.');
    }
    return CvReportSubmission(
      username: username.trim().toLowerCase(),
      reason: ReportReason.fromValue(reason),
      details: _cleanOptional(details as String?),
    );
  }

  final String username;
  final ReportReason reason;
  final String? details;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'username': username,
        'reason': reason.value,
        'details': details,
      };

  static String? _cleanOptional(String? value) {
    final String? cleaned = value?.trim();
    return cleaned == null || cleaned.isEmpty ? null : cleaned;
  }
}
