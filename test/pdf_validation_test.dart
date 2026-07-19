import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:resume_me/src/services/pdf_scanning/local_pdf_scanner.dart';
import 'package:resume_me/src/services/pdf_scanning/pdf_scan_models.dart';
import 'package:resume_me/src/services/pdf_scanning/pdfrx_pdf_document_parser.dart';

void main() {
  group('LocalPdfScanner', () {
    test('production parser accepts and counts a real two-page PDF', () async {
      final document = pw.Document();
      document
        ..addPage(
          pw.Page(
            build: (_) => pw.Text(
              'Ayesha Rahman\nExperience\nFlutter Developer\n'
              'ayesha@example.com',
            ),
          ),
        )
        ..addPage(
          pw.Page(
            build: (_) => pw.Text(
              'Education\nComputer Science\nSkills\nDart and Flutter',
            ),
          ),
        );
      final bytes = Uint8List.fromList(await document.save());

      final result = await LocalPdfScanner(
        parser: PdfrxPdfDocumentParser(initialize: () async {}),
      ).scan(
        PdfUploadCandidate(
          fileName: 'two-page-cv.pdf',
          bytes: bytes,
          mimeType: 'application/pdf',
        ),
        maximumBytes: maxCvPdfBytes,
      );

      expect(result.pageCount, 2);
      expect(result.fileSize, bytes.length);
      expect(result.requiresManualReview, isFalse);
    });

    test('runs every real stage and returns publishable metadata', () async {
      final session = _FakePdfParserSession(
        pageCount: 2,
        text: '''
Nash Example
nash@example.com
Experience
Flutter Developer
Education
Computer Science
Skills
Dart and Flutter
''',
      );
      final scanner = LocalPdfScanner(parser: _FakePdfParser(session));
      final stages = <PdfScanStage>[];

      final result = await scanner.scan(
        _candidate(),
        onProgress: (progress) => stages.add(progress.stage),
      );

      expect(stages, PdfScanStage.values);
      expect(
        PdfScanStage.values.map((stage) => stage.progress),
        orderedEquals([0.08, 0.22, 0.38, 0.56, 0.72, 0.88, 1]),
      );
      expect(result.pageCount, 2);
      expect(result.canPublishAutomatically, isTrue);
      expect(result.toJson(), isNot(contains('extractedText')));
      expect(session.disposed, isTrue);
    });

    test('rejects an empty upload before opening a parser', () async {
      final parser = _FakePdfParser(_FakePdfParserSession());

      await expectLater(
        LocalPdfScanner(parser: parser).scan(
          PdfUploadCandidate(
            fileName: 'resume.pdf',
            bytes: Uint8List(0),
            mimeType: 'application/pdf',
          ),
        ),
        _failsWith(PdfValidationFailure.emptyFile),
      );
      expect(parser.openCount, 0);
    });

    test('rejects a non-PDF extension', () async {
      final parser = _FakePdfParser(_FakePdfParserSession());

      await expectLater(
        LocalPdfScanner(parser: parser).scan(
          _candidate(fileName: 'resume.docx'),
        ),
        _failsWith(PdfValidationFailure.unsupportedFileExtension),
      );
      expect(parser.openCount, 0);
    });

    test('rejects a conflicting MIME type but permits a generic MIME',
        () async {
      final parser = _FakePdfParser(_FakePdfParserSession());
      final scanner = LocalPdfScanner(parser: parser);

      await expectLater(
        scanner.scan(_candidate(mimeType: 'image/png')),
        _failsWith(PdfValidationFailure.unsupportedMimeType),
      );

      final genericParser = _FakePdfParser(_FakePdfParserSession());
      await LocalPdfScanner(parser: genericParser).scan(
        _candidate(mimeType: 'application/octet-stream'),
      );
      expect(genericParser.openCount, 1);
    });

    test('rejects an invalid file signature', () async {
      final parser = _FakePdfParser(_FakePdfParserSession());

      await expectLater(
        LocalPdfScanner(parser: parser).scan(
          _candidate(bytes: Uint8List.fromList('not a pdf'.codeUnits)),
        ),
        _failsWith(PdfValidationFailure.invalidSignature),
      );
      expect(parser.openCount, 0);
    });

    test('rejects a file larger than 5 MB', () async {
      final bytes = Uint8List(maxHostedPdfBytes + 1)
        ..setRange(0, 5, '%PDF-'.codeUnits);
      final parser = _FakePdfParser(_FakePdfParserSession());

      await expectLater(
        LocalPdfScanner(parser: parser).scan(_candidate(bytes: bytes)),
        _failsWith(PdfValidationFailure.fileTooLarge),
      );
      expect(parser.openCount, 0);
    });

    test('accepts the exact file-size and page-count boundaries', () async {
      final bytes = Uint8List(maxHostedPdfBytes)
        ..setRange(0, 5, '%PDF-'.codeUnits);
      final result = await LocalPdfScanner(
        parser: _FakePdfParser(
          _FakePdfParserSession(pageCount: maxHostedPdfPages),
        ),
      ).scan(_candidate(bytes: bytes));

      expect(result.fileSize, maxHostedPdfBytes);
      expect(result.pageCount, maxHostedPdfPages);
    });

    test('accepts CV bytes above the resume limit when given the CV limit',
        () async {
      final bytes = Uint8List(maxResumePdfBytes + 1)
        ..setRange(0, 5, '%PDF-'.codeUnits);
      final result = await LocalPdfScanner(
        parser: _FakePdfParser(_FakePdfParserSession()),
      ).scan(
        _candidate(bytes: bytes),
        maximumBytes: maxCvPdfBytes,
      );

      expect(result.fileSize, maxResumePdfBytes + 1);
    });

    test('maps malformed and encrypted parser failures precisely', () async {
      for (final entry in {
        PdfParserFailure.malformed: PdfValidationFailure.malformedPdf,
        PdfParserFailure.encrypted: PdfValidationFailure.encryptedPdf,
      }.entries) {
        final parser = _FakePdfParser(
          _FakePdfParserSession(),
          error: PdfParserException(entry.key, 'parser rejected document'),
        );
        await expectLater(
          LocalPdfScanner(parser: parser).scan(_candidate()),
          _failsWith(entry.value),
        );
      }
    });

    test('rejects encrypted, empty, oversized, and unrenderable documents',
        () async {
      final cases = <_FailureCase>[
        _FailureCase(
          _FakePdfParserSession(isEncrypted: true),
          PdfValidationFailure.encryptedPdf,
        ),
        _FailureCase(
          _FakePdfParserSession(pageCount: 0),
          PdfValidationFailure.noPages,
        ),
        _FailureCase(
          _FakePdfParserSession(pageCount: maxHostedPdfPages + 1),
          PdfValidationFailure.tooManyPages,
        ),
        _FailureCase(
          _FakePdfParserSession(renderable: false),
          PdfValidationFailure.noRenderablePage,
        ),
      ];

      for (final testCase in cases) {
        await expectLater(
          LocalPdfScanner(
            parser: _FakePdfParser(testCase.session),
          ).scan(_candidate()),
          _failsWith(testCase.expectedFailure),
        );
        expect(testCase.session.disposed, isTrue);
      }
    });

    test('cancellation stops later stages and always disposes the parser',
        () async {
      final token = PdfScanCancellationToken();
      final session = _FakePdfParserSession();
      final stages = <PdfScanStage>[];

      await expectLater(
        LocalPdfScanner(parser: _FakePdfParser(session)).scan(
          _candidate(),
          cancellationToken: token,
          onProgress: (progress) {
            stages.add(progress.stage);
            if (progress.stage == PdfScanStage.extractingResumeText) {
              token.cancel();
            }
          },
        ),
        throwsA(isA<PdfScanCancelledException>()),
      );

      expect(stages.last, PdfScanStage.extractingResumeText);
      expect(stages, isNot(contains(PdfScanStage.runningSafetyCheck)));
      expect(session.disposed, isTrue);
    });

    test(
        'active-content hints warn without pretending to inspect or execute them',
        () async {
      final result = await LocalPdfScanner(
        parser: _FakePdfParser(_FakePdfParserSession()),
      ).scan(
        _candidate(
          bytes: Uint8List.fromList(
            '%PDF-1.7 /OpenAction /JavaScript /EmbeddedFile'.codeUnits,
          ),
        ),
      );

      expect(result.safetyWarnings, hasLength(2));
      expect(result.safetyWarnings.join(' '), contains('will not execute'));
    });
  });

  group('PdfScanResult JSON', () {
    test('round-trips only persisted scan metadata', () {
      final original = PdfScanResult(
        fileSize: 1200,
        pageCount: 2,
        resumeDecision: ResumeLikenessDecision.uncertain,
        reasons: const ['Owner confirmation is required.'],
        safetyWarnings: const [],
      );

      final restored = PdfScanResult.fromJson(original.toJson());

      expect(restored.fileSize, original.fileSize);
      expect(restored.pageCount, original.pageCount);
      expect(restored.resumeDecision, original.resumeDecision);
      expect(restored.requiresOwnerConfirmation, isTrue);
    });

    test('rejects unknown decision values', () {
      expect(
        () => PdfScanResult.fromJson({
          'fileSize': 1200,
          'pageCount': 1,
          'resumeDecision': 'futureDecision',
          'reasons': <String>[],
          'safetyWarnings': <String>[],
        }),
        throwsFormatException,
      );
    });

    test('publishing gates match each likeness decision', () {
      PdfScanResult result(ResumeLikenessDecision decision) => PdfScanResult(
            fileSize: 100,
            pageCount: 1,
            resumeDecision: decision,
            reasons: const [],
            safetyWarnings: const [],
          );

      expect(
        result(ResumeLikenessDecision.likelyResume).canPublishAutomatically,
        isTrue,
      );
      expect(
        result(ResumeLikenessDecision.uncertain).requiresOwnerConfirmation,
        isTrue,
      );
      expect(
        result(ResumeLikenessDecision.unlikelyResume).requiresManualReview,
        isTrue,
      );
    });
  });
}

Matcher _failsWith(PdfValidationFailure failure) => throwsA(
      isA<PdfValidationException>().having(
        (error) => error.failure,
        'failure',
        failure,
      ),
    );

PdfUploadCandidate _candidate({
  String fileName = 'resume.PDF',
  String? mimeType = 'application/pdf; charset=binary',
  Uint8List? bytes,
}) =>
    PdfUploadCandidate(
      fileName: fileName,
      bytes: bytes ?? Uint8List.fromList('%PDF-1.7 test'.codeUnits),
      mimeType: mimeType,
    );

class _FakePdfParser implements PdfDocumentParser {
  _FakePdfParser(this.session, {this.error});

  final _FakePdfParserSession session;
  final PdfParserException? error;
  int openCount = 0;

  @override
  Future<PdfParserSession> open(
    Uint8List bytes, {
    required String sourceName,
    PdfScanCancellationToken? cancellationToken,
  }) async {
    openCount++;
    cancellationToken?.throwIfCancelled();
    if (error case final error?) {
      throw error;
    }
    return session;
  }
}

class _FakePdfParserSession implements PdfParserSession {
  _FakePdfParserSession({
    this.isEncrypted = false,
    this.pageCount = 1,
    this.text = '''
Example Person
example@example.com
Experience
Education
Skills
''',
    this.renderable = true,
  });

  @override
  final bool isEncrypted;
  @override
  final int pageCount;
  final String text;
  final bool renderable;
  bool disposed = false;

  @override
  Future<void> dispose() async {
    disposed = true;
  }

  @override
  Future<String> extractText({
    PdfScanCancellationToken? cancellationToken,
  }) async {
    cancellationToken?.throwIfCancelled();
    return text;
  }

  @override
  Future<bool> hasRenderablePage({
    PdfScanCancellationToken? cancellationToken,
  }) async {
    cancellationToken?.throwIfCancelled();
    return renderable;
  }
}

class _FailureCase {
  const _FailureCase(this.session, this.expectedFailure);

  final _FakePdfParserSession session;
  final PdfValidationFailure expectedFailure;
}
