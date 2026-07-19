import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resume_me/src/services/pdf_scanning/pdf_scan_models.dart';
import 'package:resume_me/src/services/pdf_scanning/pdfrx_pdf_document_parser.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => switch (call.method) {
        'getTemporaryDirectory' => Directory.systemTemp.path,
        _ => null,
      },
    );
  });

  test('pdfrx parses, extracts, and renders the bundled fictional demo',
      () async {
    final data = await rootBundle.load(
      'assets/demo/cvhere-demo-resume.pdf',
    );
    final parser = PdfrxPdfDocumentParser();
    final session = await parser.open(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      sourceName: 'cvhere-demo-resume.pdf',
    );

    try {
      expect(session.isEncrypted, isFalse);
      expect(session.pageCount, 1);
      expect(await session.extractText(), contains('Ayesha Rahman'));
      expect(await session.hasRenderablePage(), isTrue);
    } finally {
      await session.dispose();
    }
  });

  test('pdfrx adapter reports malformed signed bytes as malformed', () async {
    final parser = PdfrxPdfDocumentParser();

    await expectLater(
      parser.open(
        Uint8List.fromList('%PDF-this-is-not-a-document'.codeUnits),
        sourceName: 'broken.pdf',
      ),
      throwsA(
        isA<PdfParserException>().having(
          (error) => error.failure,
          'failure',
          PdfParserFailure.malformed,
        ),
      ),
    );
  });
}
