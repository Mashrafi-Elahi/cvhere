import 'dart:typed_data';

enum AuthProviderKind { google, linkedin }

enum ResumeDecision { likelyResume, uncertain, unlikelyResume }

enum HostedDocumentKind {
  cv,
  resume;

  static HostedDocumentKind fromStorageValue(Object? value) {
    return switch (value) {
      null || 'cv' => HostedDocumentKind.cv,
      'resume' => HostedDocumentKind.resume,
      _ => throw FormatException('Unsupported document kind: $value'),
    };
  }

  String get storageValue => name;
  String get label => this == HostedDocumentKind.cv ? 'CV' : 'Résumé';
  String get lowercaseLabel => this == HostedDocumentKind.cv ? 'CV' : 'résumé';
  String get routeSegment => this == HostedDocumentKind.cv ? 'u' : 'r';
  int get maximumPdfBytes =>
      this == HostedDocumentKind.cv ? 10 * 1024 * 1024 : 5 * 1024 * 1024;
  bool get isTemporary => this == HostedDocumentKind.resume;
  Duration? get publicationLifetime =>
      isTemporary ? const Duration(days: 30) : null;
}

extension ResumeDecisionStorage on ResumeDecision {
  String get storageValue => switch (this) {
        ResumeDecision.likelyResume => 'likely_resume',
        ResumeDecision.uncertain => 'uncertain',
        ResumeDecision.unlikelyResume => 'unlikely_resume',
      };
}

enum PublicCvAvailability { available, unpublished, missing, failed }

class AccountIdentity {
  const AccountIdentity({
    required this.id,
    required this.email,
    required this.emailVerified,
    this.displayName,
  });

  factory AccountIdentity.fromJson(Map<String, dynamic> json) {
    return AccountIdentity(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      emailVerified: json['emailVerified'] as bool? ?? false,
      displayName: json['displayName'] as String?,
    );
  }

  final String id;
  final String email;
  final bool emailVerified;
  final String? displayName;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'email': email,
        'emailVerified': emailVerified,
        'displayName': displayName,
      };
}

class ValidatedPdfUpload {
  const ValidatedPdfUpload({
    required this.bytes,
    required this.originalFilename,
    required this.pageCount,
    required this.decision,
    required this.reasons,
  });

  final Uint8List bytes;
  final String originalFilename;
  final int pageCount;
  final ResumeDecision decision;
  final List<String> reasons;

  int get fileSize => bytes.lengthInBytes;
}

class HostedCvRecord {
  const HostedCvRecord({
    required this.ownerId,
    required this.username,
    required this.displayName,
    required this.originalFilename,
    required this.fileSize,
    required this.pageCount,
    required this.scanStatus,
    required this.isPublished,
    required this.updatedAt,
    this.documentKind = HostedDocumentKind.cv,
    this.professionalTitle,
    this.localBytes,
    this.publishedCvId,
    this.privatePdfUri,
    this.expiresAt,
  });

  factory HostedCvRecord.fromJson(Map<String, dynamic> json) {
    return HostedCvRecord(
      ownerId: json['ownerId'] as String? ?? '',
      username: json['username'] as String? ?? '',
      displayName: json['displayName'] as String? ?? '',
      originalFilename: json['originalFilename'] as String? ?? '',
      fileSize: (json['fileSize'] as num?)?.toInt() ?? 0,
      pageCount: (json['pageCount'] as num?)?.toInt() ?? 0,
      scanStatus: json['scanStatus'] as String? ?? 'unknown',
      isPublished: json['isPublished'] as bool? ?? false,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      documentKind: HostedDocumentKind.fromStorageValue(json['documentKind']),
      professionalTitle: json['professionalTitle'] as String?,
      publishedCvId: json['publishedCvId'] as String?,
      expiresAt: DateTime.tryParse(json['expiresAt'] as String? ?? ''),
    );
  }

  final String ownerId;
  final String username;
  final String displayName;
  final String? professionalTitle;
  final String originalFilename;
  final int fileSize;
  final int pageCount;
  final String scanStatus;
  final bool isPublished;
  final DateTime updatedAt;
  final HostedDocumentKind documentKind;
  final Uint8List? localBytes;
  final String? publishedCvId;
  final Uri? privatePdfUri;
  final DateTime? expiresAt;

  HostedCvRecord copyWith({
    String? username,
    String? displayName,
    String? professionalTitle,
    String? originalFilename,
    int? fileSize,
    int? pageCount,
    String? scanStatus,
    bool? isPublished,
    DateTime? updatedAt,
    HostedDocumentKind? documentKind,
    Uint8List? localBytes,
    bool clearLocalBytes = false,
    String? publishedCvId,
    Uri? privatePdfUri,
    DateTime? expiresAt,
    bool clearExpiresAt = false,
  }) {
    return HostedCvRecord(
      ownerId: ownerId,
      username: username ?? this.username,
      displayName: displayName ?? this.displayName,
      professionalTitle: professionalTitle ?? this.professionalTitle,
      originalFilename: originalFilename ?? this.originalFilename,
      fileSize: fileSize ?? this.fileSize,
      pageCount: pageCount ?? this.pageCount,
      scanStatus: scanStatus ?? this.scanStatus,
      isPublished: isPublished ?? this.isPublished,
      updatedAt: updatedAt ?? this.updatedAt,
      documentKind: documentKind ?? this.documentKind,
      localBytes: clearLocalBytes ? null : (localBytes ?? this.localBytes),
      publishedCvId: publishedCvId ?? this.publishedCvId,
      privatePdfUri: privatePdfUri ?? this.privatePdfUri,
      expiresAt: clearExpiresAt ? null : (expiresAt ?? this.expiresAt),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'ownerId': ownerId,
        'username': username,
        'displayName': displayName,
        'professionalTitle': professionalTitle,
        'originalFilename': originalFilename,
        'fileSize': fileSize,
        'pageCount': pageCount,
        'scanStatus': scanStatus,
        'isPublished': isPublished,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
        'documentKind': documentKind.storageValue,
        'publishedCvId': publishedCvId,
        'expiresAt': expiresAt?.toUtc().toIso8601String(),
      };

  bool get hasPdf =>
      originalFilename.isNotEmpty &&
      (localBytes != null || privatePdfUri != null);

  bool get isExpired =>
      expiresAt != null && !expiresAt!.isAfter(DateTime.now().toUtc());

  PublicCvRecord asOwnerPreview() {
    return PublicCvRecord(
      availability: PublicCvAvailability.available,
      username: username,
      displayName: displayName,
      professionalTitle: professionalTitle,
      updatedAt: updatedAt,
      documentKind: documentKind,
      pdfBytes: localBytes,
      signedPdfUri: privatePdfUri,
      publishedCvId: publishedCvId,
      expiresAt: expiresAt,
    );
  }
}

class PublicCvRecord {
  const PublicCvRecord({
    required this.availability,
    required this.username,
    this.displayName,
    this.professionalTitle,
    this.updatedAt,
    this.pdfBytes,
    this.signedPdfUri,
    this.message,
    this.publishedCvId,
    this.documentKind = HostedDocumentKind.cv,
    this.expiresAt,
  });

  final PublicCvAvailability availability;
  final String username;
  final String? displayName;
  final String? professionalTitle;
  final DateTime? updatedAt;
  final Uint8List? pdfBytes;
  final Uri? signedPdfUri;
  final String? message;
  final String? publishedCvId;
  final HostedDocumentKind documentKind;
  final DateTime? expiresAt;

  bool get canDisplayPdf =>
      availability == PublicCvAvailability.available &&
      (pdfBytes != null || signedPdfUri != null);

  bool get isExpired =>
      expiresAt != null && !expiresAt!.isAfter(DateTime.now().toUtc());
}

class HostingException implements Exception {
  const HostingException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

class CvRecentView {
  const CvRecentView({
    required this.viewedAt,
    required this.country,
    required this.source,
    required this.deviceCategory,
    this.trackingLinkId,
  });

  final DateTime viewedAt;
  final String country;
  final String source;
  final String deviceCategory;
  final String? trackingLinkId;
}

class TrackingLinkRecord {
  const TrackingLinkRecord({
    required this.id,
    required this.privateLabel,
    required this.code,
    required this.isEnabled,
    required this.createdAt,
    required this.viewCount,
    required this.uniqueVisitors,
    this.company,
    this.jobTitle,
    this.lastViewedAt,
  });

  final String id;
  final String privateLabel;
  final String? company;
  final String? jobTitle;
  final String code;
  final bool isEnabled;
  final DateTime createdAt;
  final int viewCount;
  final int uniqueVisitors;
  final DateTime? lastViewedAt;

  TrackingLinkRecord copyWith({
    String? privateLabel,
    String? company,
    String? jobTitle,
    bool? isEnabled,
  }) {
    return TrackingLinkRecord(
      id: id,
      privateLabel: privateLabel ?? this.privateLabel,
      company: company ?? this.company,
      jobTitle: jobTitle ?? this.jobTitle,
      code: code,
      isEnabled: isEnabled ?? this.isEnabled,
      createdAt: createdAt,
      viewCount: viewCount,
      uniqueVisitors: uniqueVisitors,
      lastViewedAt: lastViewedAt,
    );
  }
}

class CvInsightsData {
  const CvInsightsData({
    required this.rangeDays,
    required this.totalViews,
    required this.uniqueVisitors,
    required this.viewsToday,
    required this.viewsInRange,
    required this.topCountries,
    required this.topSources,
    required this.recentActivity,
    required this.trackingLinks,
    this.lastViewedAt,
  });

  final int rangeDays;
  final int totalViews;
  final int uniqueVisitors;
  final int viewsToday;
  final int viewsInRange;
  final DateTime? lastViewedAt;
  final Map<String, int> topCountries;
  final Map<String, int> topSources;
  final List<CvRecentView> recentActivity;
  final List<TrackingLinkRecord> trackingLinks;

  factory CvInsightsData.empty({int rangeDays = 7}) {
    return CvInsightsData(
      rangeDays: rangeDays,
      totalViews: 0,
      uniqueVisitors: 0,
      viewsToday: 0,
      viewsInRange: 0,
      topCountries: const <String, int>{},
      topSources: const <String, int>{},
      recentActivity: const <CvRecentView>[],
      trackingLinks: const <TrackingLinkRecord>[],
    );
  }
}
