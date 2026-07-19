import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:resume_me/src/hosting/host_models.dart';
import 'package:resume_me/src/models/hosting_state.dart';

void main() {
  group('ProfileState JSON', () {
    test('round-trips profile state and normalizes the username', () {
      final ProfileState profile = ProfileState(
        userId: 'user-1',
        username: 'Nash-CV',
        displayName: 'Nash',
        professionalTitle: 'Flutter developer',
        createdAt: DateTime.utc(2026, 7, 19, 10),
        updatedAt: DateTime.utc(2026, 7, 19, 11),
      );

      final Map<String, dynamic> json = _deepCopy(profile.toJson());
      final ProfileState decoded = ProfileState.fromJson(json);

      expect(decoded.username, 'nash-cv');
      expect(decoded.displayName, 'Nash');
      expect(decoded.professionalTitle, 'Flutter developer');
      expect(decoded.updatedAt, DateTime.utc(2026, 7, 19, 11));
    });

    test('rejects invalid or reserved usernames', () {
      expect(
        () => ProfileState(
          userId: 'user-1',
          username: 'profile',
          displayName: '',
          createdAt: DateTime.utc(2026),
          updatedAt: DateTime.utc(2026),
        ),
        throwsFormatException,
      );
    });
  });

  group('PublishedCvState JSON', () {
    test('round-trips a valid published CV', () {
      final PublishedCvState state = PublishedCvState(
        id: 'cv-1',
        userId: 'user-1',
        username: 'nash-cv',
        storagePath: 'user-1/current.pdf',
        originalFilename: 'resume.pdf',
        fileSize: 512000,
        pageCount: 2,
        scanStatus: CvScanStatus.likelyResume,
        isPublished: true,
        publishedAt: DateTime.utc(2026, 7, 19, 12),
        updatedAt: DateTime.utc(2026, 7, 19, 12),
      );

      final PublishedCvState decoded = PublishedCvState.fromJson(
        _deepCopy(state.toJson()),
      );

      expect(decoded.scanStatus, CvScanStatus.likelyResume);
      expect(decoded.pageCount, 2);
      expect(decoded.isPublished, isTrue);
      expect(decoded.publishedAt, DateTime.utc(2026, 7, 19, 12));
    });

    test('rejects unknown states, unsafe sizes and incomplete publication', () {
      final Map<String, dynamic> json = <String, dynamic>{
        'id': 'cv-1',
        'user_id': 'user-1',
        'username': 'nash-cv',
        'storage_path': 'user-1/current.pdf',
        'original_filename': 'resume.pdf',
        'file_size': 100,
        'page_count': 1,
        'scan_status': 'future_status',
        'is_published': false,
        'published_at': null,
        'updated_at': '2026-07-19T12:00:00.000Z',
      };
      expect(
        () => PublishedCvState.fromJson(json),
        throwsFormatException,
      );

      expect(
        () => PublishedCvState(
          id: 'cv-1',
          userId: 'user-1',
          username: 'nash-cv',
          storagePath: 'user-1/current.pdf',
          originalFilename: 'resume.pdf',
          fileSize: PublishedCvState.maximumPdfBytes + 1,
          pageCount: 1,
          scanStatus: CvScanStatus.likelyResume,
          isPublished: false,
          updatedAt: DateTime.utc(2026),
        ),
        throwsFormatException,
      );

      expect(
        () => PublishedCvState(
          id: 'cv-1',
          userId: 'user-1',
          username: 'nash-cv',
          storagePath: 'user-1/current.pdf',
          originalFilename: 'resume.pdf',
          fileSize: 100,
          pageCount: 1,
          scanStatus: CvScanStatus.likelyResume,
          isPublished: true,
          updatedAt: DateTime.utc(2026),
        ),
        throwsFormatException,
      );
    });

    test('requires an explicit bounded expiry for a published resume', () {
      final PublishedCvState resume = PublishedCvState(
        id: 'resume-1',
        userId: 'user-1',
        username: 'nash-cv',
        storagePath: 'user-1/resume/versions/file.pdf',
        originalFilename: 'application.pdf',
        fileSize: PublishedCvState.maximumResumePdfBytes,
        pageCount: 2,
        scanStatus: CvScanStatus.likelyResume,
        isPublished: true,
        publishedAt: DateTime.utc(2026, 7, 20),
        updatedAt: DateTime.utc(2026, 7, 20),
        documentKind: HostedDocumentKind.resume,
        expiresAt: DateTime.utc(2026, 8, 19),
      );

      final PublishedCvState decoded = PublishedCvState.fromJson(
        _deepCopy(resume.toJson()),
      );
      expect(decoded.documentKind, HostedDocumentKind.resume);
      expect(decoded.expiresAt, DateTime.utc(2026, 8, 19));

      expect(
        () => PublishedCvState(
          id: 'resume-1',
          userId: 'user-1',
          username: 'nash-cv',
          storagePath: 'user-1/resume/versions/file.pdf',
          originalFilename: 'application.pdf',
          fileSize: PublishedCvState.maximumResumePdfBytes + 1,
          pageCount: 1,
          scanStatus: CvScanStatus.likelyResume,
          isPublished: false,
          updatedAt: DateTime.utc(2026),
          documentKind: HostedDocumentKind.resume,
        ),
        throwsFormatException,
      );
    });
  });
}

Map<String, dynamic> _deepCopy(Map<String, dynamic> json) =>
    jsonDecode(jsonEncode(json)) as Map<String, dynamic>;
