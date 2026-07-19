import '../hosting/host_models.dart';
import '../services/username_policy.dart';

enum CvScanStatus {
  reading,
  verifying,
  checkingPages,
  extractingText,
  safetyCheck,
  preparingPreview,
  likelyResume,
  uncertain,
  unlikelyResume,
  failed;

  static CvScanStatus fromValue(String value) {
    for (final CvScanStatus status in CvScanStatus.values) {
      if (status.name == value) return status;
    }
    throw FormatException('Unsupported scan status: $value');
  }
}

class ProfileState {
  ProfileState({
    required this.userId,
    required String username,
    required this.displayName,
    required this.createdAt,
    required this.updatedAt,
    this.professionalTitle,
  }) : username = UsernamePolicy.normalize(username) {
    if (userId.isEmpty) {
      throw const FormatException('Profile user ID is required.');
    }
    final String? usernameError = UsernamePolicy.validationMessage(username);
    if (usernameError != null) {
      throw FormatException('Invalid profile username: $usernameError');
    }
  }

  factory ProfileState.fromJson(Map<String, dynamic> json) => ProfileState(
        userId: _requiredString(json, 'user_id'),
        username: _requiredString(json, 'username'),
        displayName: _requiredString(json, 'display_name', allowEmpty: true),
        professionalTitle: _optionalString(json, 'professional_title'),
        createdAt: _requiredDateTime(json, 'created_at'),
        updatedAt: _requiredDateTime(json, 'updated_at'),
      );

  final String userId;
  final String username;
  final String displayName;
  final String? professionalTitle;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'user_id': userId,
        'username': username,
        'display_name': displayName,
        'professional_title': professionalTitle,
        'created_at': createdAt.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };
}

class PublishedCvState {
  PublishedCvState({
    required this.id,
    required this.userId,
    required String username,
    required this.storagePath,
    required this.originalFilename,
    required this.fileSize,
    required this.pageCount,
    required this.scanStatus,
    required this.isPublished,
    required this.updatedAt,
    this.documentKind = HostedDocumentKind.cv,
    this.publishedAt,
    this.expiresAt,
  }) : username = UsernamePolicy.normalize(username) {
    if (id.isEmpty || userId.isEmpty || storagePath.isEmpty) {
      throw const FormatException(
        'CV ID, user ID and storage path are required.',
      );
    }
    final String? usernameError = UsernamePolicy.validationMessage(username);
    if (usernameError != null) {
      throw FormatException('Invalid CV username: $usernameError');
    }
    if (fileSize <= 0 || fileSize > documentKind.maximumPdfBytes) {
      throw const FormatException(
          'PDF file size is outside the allowed range.');
    }
    if (pageCount <= 0 || pageCount > maximumPdfPages) {
      throw const FormatException(
          'PDF page count is outside the allowed range.');
    }
    if (isPublished && publishedAt == null) {
      throw const FormatException(
        'A published CV must include its publication time.',
      );
    }
    if (!isPublished && (publishedAt != null || expiresAt != null)) {
      throw const FormatException(
        'A private document cannot retain a publication window.',
      );
    }
    if (documentKind == HostedDocumentKind.cv && expiresAt != null) {
      throw const FormatException('A CV publication does not expire.');
    }
    if (documentKind == HostedDocumentKind.resume &&
        isPublished &&
        (expiresAt == null || !expiresAt!.isAfter(publishedAt!))) {
      throw const FormatException(
        'A published résumé must have a valid expiry time.',
      );
    }
  }

  factory PublishedCvState.fromJson(Map<String, dynamic> json) {
    final Object? isPublished = json['is_published'];
    if (isPublished is! bool) {
      throw const FormatException('is_published must be a boolean.');
    }
    return PublishedCvState(
      id: _requiredString(json, 'id'),
      userId: _requiredString(json, 'user_id'),
      username: _requiredString(json, 'username'),
      storagePath: _requiredString(json, 'storage_path'),
      originalFilename: _requiredString(json, 'original_filename'),
      fileSize: _requiredInt(json, 'file_size'),
      pageCount: _requiredInt(json, 'page_count'),
      scanStatus: CvScanStatus.fromValue(
        _requiredString(json, 'scan_status'),
      ),
      isPublished: isPublished,
      publishedAt: _optionalDateTime(json, 'published_at'),
      updatedAt: _requiredDateTime(json, 'updated_at'),
      documentKind: HostedDocumentKind.fromStorageValue(
        json['document_kind'],
      ),
      expiresAt: _optionalDateTime(json, 'expires_at'),
    );
  }

  static const int maximumPdfBytes = 10 * 1024 * 1024;
  static const int maximumResumePdfBytes = 5 * 1024 * 1024;
  static const int maximumPdfPages = 10;

  final String id;
  final String userId;
  final String username;

  /// Owner-only metadata; public DTOs must not expose this path.
  final String storagePath;
  final String originalFilename;
  final int fileSize;
  final int pageCount;
  final CvScanStatus scanStatus;
  final bool isPublished;
  final DateTime? publishedAt;
  final DateTime updatedAt;
  final HostedDocumentKind documentKind;
  final DateTime? expiresAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'user_id': userId,
        'username': username,
        'storage_path': storagePath,
        'original_filename': originalFilename,
        'file_size': fileSize,
        'page_count': pageCount,
        'scan_status': scanStatus.name,
        'is_published': isPublished,
        'published_at': publishedAt?.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'document_kind': documentKind.storageValue,
        'expires_at': expiresAt?.toUtc().toIso8601String(),
      };
}

String _requiredString(
  Map<String, dynamic> json,
  String key, {
  bool allowEmpty = false,
}) {
  final Object? value = json[key];
  if (value is! String || (!allowEmpty && value.trim().isEmpty)) {
    throw FormatException('$key must be a string.');
  }
  return value;
}

String? _optionalString(Map<String, dynamic> json, String key) {
  final Object? value = json[key];
  if (value == null) return null;
  if (value is! String) throw FormatException('$key must be text.');
  final String cleaned = value.trim();
  return cleaned.isEmpty ? null : cleaned;
}

int _requiredInt(Map<String, dynamic> json, String key) {
  final Object? value = json[key];
  if (value is! int) throw FormatException('$key must be an integer.');
  return value;
}

DateTime _requiredDateTime(Map<String, dynamic> json, String key) {
  final String value = _requiredString(json, key);
  final DateTime? parsed = DateTime.tryParse(value);
  if (parsed == null) throw FormatException('$key is not a valid timestamp.');
  return parsed;
}

DateTime? _optionalDateTime(Map<String, dynamic> json, String key) {
  final Object? value = json[key];
  if (value == null) return null;
  if (value is! String) throw FormatException('$key must be a timestamp.');
  final DateTime? parsed = DateTime.tryParse(value);
  if (parsed == null) throw FormatException('$key is not a valid timestamp.');
  return parsed;
}
