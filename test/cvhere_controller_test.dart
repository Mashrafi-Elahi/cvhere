import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:resume_me/src/hosting/cvhere_controller.dart';
import 'package:resume_me/src/hosting/host_models.dart';
import 'package:resume_me/src/hosting/local_hosting_backend.dart';
import 'package:resume_me/src/services/pdf_scanning/local_pdf_scanner.dart';
import 'package:resume_me/src/services/pdf_scanning/pdf_scan_models.dart';

void main() {
  group('CvHereController hosting journey', () {
    test(
      'validated upload can publish, resolve publicly, and unpublish',
      () async {
        final LocalHostingBackend backend = LocalHostingBackend(persist: false);
        final CvHereController controller = CvHereController(
          backend: backend,
          pdfScanner: const LocalPdfScanner(
            parser: _ImmediateParser(
              pageCount: 2,
              extractedText: _resumeText,
            ),
          ),
        );
        addTearDown(controller.dispose);

        await controller.initialize();
        expect(
          await controller.signUp(
            email: 'owner@gmail.com',
            password: 'correct-horse',
            displayName: 'Ayesha Rahman',
          ),
          isTrue,
        );
        expect(
          await controller.claimUsername(
            username: 'ayesha-rahman',
            displayName: 'Ayesha Rahman',
            professionalTitle: 'Software Engineer',
          ),
          isTrue,
        );

        final PdfUploadCandidate candidate = PdfUploadCandidate(
          fileName: 'ayesha-resume.pdf',
          mimeType: 'application/pdf',
          bytes: _pdfBytes(1),
        );
        expect(await controller.scanPdf(candidate), isTrue);
        expect(controller.scanResult?.pageCount, 2);
        expect(controller.hasUploadReady, isTrue);
        expect(
          await controller.uploadValidatedPdf(
            username: 'ayesha-rahman',
            displayName: 'Ayesha Rahman',
            professionalTitle: 'Software Engineer',
          ),
          isTrue,
        );
        expect(controller.ownerCv?.isPublished, isFalse);

        expect(await controller.setPublished(true), isTrue);
        expect(controller.ownerCv?.isPublished, isTrue);
        expect(await controller.signOut(), isTrue);
        expect(controller.isAuthenticated, isFalse);
        final PublicCvRecord publicCv =
            await controller.resolvePublicCv('AYESHA-RAHMAN');
        expect(publicCv.availability, PublicCvAvailability.available);
        expect(publicCv.displayName, 'Ayesha Rahman');
        expect(publicCv.pdfBytes, orderedEquals(candidate.bytes));

        expect(
          await controller.signIn(
            email: 'owner@gmail.com',
            password: 'correct-horse',
          ),
          isTrue,
        );
        final PdfUploadCandidate replacement = PdfUploadCandidate(
          fileName: 'ayesha-resume-v2.pdf',
          mimeType: 'application/pdf',
          bytes: _pdfBytes(9),
        );
        expect(await controller.scanPdf(replacement), isTrue);
        expect(
          await controller.uploadValidatedPdf(
            username: 'ayesha-rahman',
            displayName: 'Ayesha Rahman',
            professionalTitle: 'Software Engineer',
          ),
          isTrue,
        );
        expect(await controller.setPublished(true), isTrue);
        expect(await controller.signOut(), isTrue);
        final PublicCvRecord replaced =
            await controller.resolvePublicCv('ayesha-rahman');
        expect(replaced.pdfBytes, orderedEquals(replacement.bytes));

        expect(
          await controller.signIn(
            email: 'owner@gmail.com',
            password: 'correct-horse',
          ),
          isTrue,
        );
        expect(await controller.setPublished(false), isTrue);
        expect(controller.ownerCv?.isPublished, isFalse);
        expect(await controller.signOut(), isTrue);
        final PublicCvRecord hiddenCv =
            await controller.resolvePublicCv('ayesha-rahman');
        expect(hiddenCv.availability, PublicCvAvailability.unpublished);
        expect(hiddenCv.canDisplayPdf, isFalse);
      },
    );

    test('a stale scan cannot replace the newer scan result', () async {
      final _RaceParser parser = _RaceParser(
        secondSession: _FakeSession(
          pageCount: 3,
          extractedText: _resumeText,
        ),
      );
      final CvHereController controller = CvHereController(
        backend: LocalHostingBackend(persist: false),
        pdfScanner: LocalPdfScanner(parser: parser),
      );
      addTearDown(controller.dispose);
      await controller.initialize();

      final Future<bool> firstScan = controller.scanPdf(
        PdfUploadCandidate(
          fileName: 'old.pdf',
          mimeType: 'application/pdf',
          bytes: _pdfBytes(1),
        ),
      );
      await _waitUntil(() => parser.openCount == 1);

      final Future<bool> secondScan = controller.scanPdf(
        PdfUploadCandidate(
          fileName: 'new.pdf',
          mimeType: 'application/pdf',
          bytes: _pdfBytes(2),
        ),
      );
      expect(await secondScan, isTrue);
      expect(controller.uploadCandidate?.fileName, 'new.pdf');
      expect(controller.scanResult?.pageCount, 3);

      parser.releaseFirst(
        _FakeSession(pageCount: 1, extractedText: 'not a resume'),
      );
      expect(await firstScan, isFalse);
      expect(controller.uploadCandidate?.fileName, 'new.pdf');
      expect(controller.scanResult?.pageCount, 3);
      expect(controller.scanning, isFalse);
    });

    test(
      'CV and temporary resume publish independently under one username',
      () async {
        final LocalHostingBackend backend = LocalHostingBackend(persist: false);
        final CvHereController controller = CvHereController(
          backend: backend,
          pdfScanner: const LocalPdfScanner(
            parser: _ImmediateParser(
              pageCount: 2,
              extractedText: _resumeText,
            ),
          ),
        );
        addTearDown(controller.dispose);

        await controller.initialize();
        await controller.signUp(
          email: 'two-slots@gmail.com',
          password: 'correct-horse',
          displayName: 'Two Slots',
        );
        await controller.claimUsername(
          username: 'two-slots',
          displayName: 'Two Slots',
        );

        await controller.scanPdf(
          PdfUploadCandidate(
            fileName: 'career-cv.pdf',
            bytes: _pdfBytes(3),
          ),
          documentKind: HostedDocumentKind.cv,
        );
        await controller.uploadValidatedPdf(
          username: 'two-slots',
          displayName: 'Two Slots',
          documentKind: HostedDocumentKind.cv,
        );
        await controller.setPublished(
          true,
          documentKind: HostedDocumentKind.cv,
        );

        controller.selectDocumentKind(HostedDocumentKind.resume);
        await controller.scanPdf(
          PdfUploadCandidate(
            fileName: 'job-resume.pdf',
            bytes: _pdfBytes(4),
          ),
          documentKind: HostedDocumentKind.resume,
        );
        await controller.uploadValidatedPdf(
          username: 'two-slots',
          displayName: 'Two Slots',
          documentKind: HostedDocumentKind.resume,
        );
        await controller.setPublished(
          true,
          documentKind: HostedDocumentKind.resume,
        );

        expect(controller.ownerCv?.isPublished, isTrue);
        expect(controller.ownerCv?.expiresAt, isNull);
        expect(controller.ownerResume?.isPublished, isTrue);
        expect(controller.ownerResume?.expiresAt, isNotNull);
        expect(
          controller.ownerResume!.expiresAt!.difference(DateTime.now()).inDays,
          inInclusiveRange(29, 30),
        );

        final PublicCvRecord publicCv = await controller.resolvePublicCv(
          'two-slots',
          documentKind: HostedDocumentKind.cv,
        );
        final PublicCvRecord publicResume = await controller.resolvePublicCv(
          'two-slots',
          documentKind: HostedDocumentKind.resume,
        );
        expect(publicCv.documentKind, HostedDocumentKind.cv);
        expect(publicResume.documentKind, HostedDocumentKind.resume);

        await controller.setPublished(
          false,
          documentKind: HostedDocumentKind.resume,
        );
        expect(controller.ownerResume?.isPublished, isFalse);
        expect(controller.ownerCv?.isPublished, isTrue);
      },
    );

    test('cancelling an in-flight scan clears only staged data', () async {
      final _RaceParser parser = _RaceParser(
        secondSession: _FakeSession(
          pageCount: 2,
          extractedText: _resumeText,
        ),
      );
      final CvHereController controller = CvHereController(
        backend: LocalHostingBackend(persist: false),
        pdfScanner: LocalPdfScanner(parser: parser),
      );
      addTearDown(controller.dispose);
      await controller.initialize();

      final Future<bool> scan = controller.scanPdf(
        PdfUploadCandidate(
          fileName: 'cancelled.pdf',
          mimeType: 'application/pdf',
          bytes: _pdfBytes(1),
        ),
      );
      await _waitUntil(() => parser.openCount == 1);
      expect(controller.scanning, isTrue);

      controller.cancelScan();
      expect(controller.scanning, isFalse);
      expect(controller.uploadCandidate, isNull);
      expect(controller.scanResult, isNull);
      expect(controller.notice, contains('Nothing was uploaded'));

      parser.releaseFirst(
        _FakeSession(pageCount: 1, extractedText: _resumeText),
      );
      expect(await scan, isFalse);
      expect(controller.uploadCandidate, isNull);
      expect(controller.scanResult, isNull);
    });

    test('a stale insights response cannot replace the latest range', () async {
      final _InsightsRaceBackend backend = _InsightsRaceBackend();
      final CvHereController controller = CvHereController(
        backend: backend,
        pdfScanner: const LocalPdfScanner(
          parser: _ImmediateParser(
            pageCount: 1,
            extractedText: _resumeText,
          ),
        ),
      );
      addTearDown(controller.dispose);
      await controller.initialize();
      await controller.signUp(
        email: 'insights-owner@gmail.com',
        password: 'correct-horse',
        displayName: 'Insights Owner',
      );
      await controller.claimUsername(
        username: 'insights-owner',
        displayName: 'Insights Owner',
      );
      await controller.scanPdf(
        PdfUploadCandidate(
          fileName: 'insights.pdf',
          mimeType: 'application/pdf',
          bytes: _pdfBytes(4),
        ),
      );
      await controller.uploadValidatedPdf(
        username: 'insights-owner',
        displayName: 'Insights Owner',
      );

      final Future<void> first = controller.loadInsights(days: 7);
      await _waitUntil(() => backend.requests.length == 1);
      final Future<void> second = controller.loadInsights(days: 90);
      await _waitUntil(() => backend.requests.length == 2);

      backend.requests[1].complete(CvInsightsData.empty(rangeDays: 90));
      await second;
      backend.requests[0].complete(CvInsightsData.empty(rangeDays: 7));
      await first;

      expect(controller.insights?.rangeDays, 90);
      expect(controller.insightsLoading, isFalse);
      expect(controller.insightsError, isNull);
    });
  });
}

const String _resumeText = '''
Ayesha Rahman
ayesha@gmail.com
+880 1712 345678
Resume
Summary
Software engineer building accessible products.
Experience
Software Engineer at Example Limited
Education
BSc in Computer Science
Skills
Flutter, Dart, SQL
Projects
Public portfolio and delivery tools
Certifications
Cloud fundamentals
''';

Uint8List _pdfBytes(int marker) =>
    Uint8List.fromList(<int>[0x25, 0x50, 0x44, 0x46, 0x2D, marker]);

Future<void> _waitUntil(bool Function() predicate) async {
  for (var attempt = 0; attempt < 50; attempt++) {
    if (predicate()) return;
    await Future<void>.delayed(Duration.zero);
  }
  fail('The asynchronous operation did not reach the expected state.');
}

class _ImmediateParser implements PdfDocumentParser {
  const _ImmediateParser({
    required this.pageCount,
    required this.extractedText,
  });

  final int pageCount;
  final String extractedText;

  @override
  Future<PdfParserSession> open(
    Uint8List bytes, {
    required String sourceName,
    PdfScanCancellationToken? cancellationToken,
  }) async {
    cancellationToken?.throwIfCancelled();
    return _FakeSession(
      pageCount: pageCount,
      extractedText: extractedText,
    );
  }
}

class _RaceParser implements PdfDocumentParser {
  _RaceParser({required this.secondSession});

  final PdfParserSession secondSession;
  final Completer<PdfParserSession> _firstSession =
      Completer<PdfParserSession>();
  int openCount = 0;

  @override
  Future<PdfParserSession> open(
    Uint8List bytes, {
    required String sourceName,
    PdfScanCancellationToken? cancellationToken,
  }) {
    openCount++;
    if (openCount == 1) return _firstSession.future;
    return Future<PdfParserSession>.value(secondSession);
  }

  void releaseFirst(PdfParserSession session) {
    if (!_firstSession.isCompleted) _firstSession.complete(session);
  }
}

class _FakeSession implements PdfParserSession {
  _FakeSession({
    required this.pageCount,
    required this.extractedText,
  });

  @override
  final int pageCount;

  final String extractedText;
  final bool renderable = true;

  @override
  final bool isEncrypted = false;

  @override
  Future<void> dispose() async {}

  @override
  Future<String> extractText({
    PdfScanCancellationToken? cancellationToken,
  }) async {
    cancellationToken?.throwIfCancelled();
    return extractedText;
  }

  @override
  Future<bool> hasRenderablePage({
    PdfScanCancellationToken? cancellationToken,
  }) async {
    cancellationToken?.throwIfCancelled();
    return renderable;
  }
}

class _InsightsRaceBackend extends LocalHostingBackend {
  _InsightsRaceBackend() : super(persist: false);

  final List<Completer<CvInsightsData>> requests =
      <Completer<CvInsightsData>>[];

  @override
  Future<CvInsightsData> loadInsights({
    required String publishedCvId,
    required int days,
  }) {
    final Completer<CvInsightsData> request = Completer<CvInsightsData>();
    requests.add(request);
    return request.future;
  }
}
