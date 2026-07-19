import 'package:flutter_test/flutter_test.dart';
import 'package:resume_me/src/hosting/host_models.dart';

void main() {
  test('legacy hosted JSON remains a CV without losing its metadata', () {
    final HostedCvRecord record = HostedCvRecord.fromJson(
      <String, dynamic>{
        'ownerId': 'owner-1',
        'username': 'nash',
        'displayName': 'Nash',
        'originalFilename': 'career.pdf',
        'fileSize': 1200,
        'pageCount': 2,
        'scanStatus': 'likely_resume',
        'isPublished': true,
        'updatedAt': '2026-07-20T00:00:00.000Z',
        'publishedCvId': 'cv-1',
      },
    );

    expect(record.documentKind, HostedDocumentKind.cv);
    expect(record.originalFilename, 'career.pdf');
    expect(record.publishedCvId, 'cv-1');
  });

  test('temporary resume metadata and limits round-trip explicitly', () {
    final DateTime expiry = DateTime.utc(2026, 8, 19);
    final HostedCvRecord record = HostedCvRecord(
      ownerId: 'owner-1',
      username: 'nash',
      displayName: 'Nash',
      originalFilename: 'application-resume.pdf',
      fileSize: 2400,
      pageCount: 1,
      scanStatus: 'likely_resume',
      isPublished: true,
      updatedAt: DateTime.utc(2026, 7, 20),
      documentKind: HostedDocumentKind.resume,
      publishedCvId: 'resume-1',
      expiresAt: expiry,
    );

    final HostedCvRecord restored = HostedCvRecord.fromJson(record.toJson());

    expect(restored.documentKind, HostedDocumentKind.resume);
    expect(restored.expiresAt, expiry);
    expect(HostedDocumentKind.cv.maximumPdfBytes, 10 * 1024 * 1024);
    expect(HostedDocumentKind.resume.maximumPdfBytes, 5 * 1024 * 1024);
    expect(HostedDocumentKind.cv.routeSegment, 'u');
    expect(HostedDocumentKind.resume.routeSegment, 'r');
  });

  test('unknown document kinds are rejected instead of treated as CV', () {
    expect(
      () => HostedDocumentKind.fromStorageValue('portfolio'),
      throwsFormatException,
    );
  });
}
