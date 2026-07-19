import 'dart:typed_data';

import 'package:pdfrx/pdfrx.dart';

import 'pdf_scan_models.dart';

typedef PdfrxInitializer = Future<void> Function();

class PdfrxPdfDocumentParser implements PdfDocumentParser {
  PdfrxPdfDocumentParser({PdfrxInitializer? initialize})
      : _initialize = initialize ?? pdfrxFlutterInitialize;

  final PdfrxInitializer _initialize;

  @override
  Future<PdfParserSession> open(
    Uint8List bytes, {
    required String sourceName,
    PdfScanCancellationToken? cancellationToken,
  }) async {
    cancellationToken?.throwIfCancelled();
    await _initialize();
    cancellationToken?.throwIfCancelled();

    try {
      final document = await PdfDocument.openData(
        bytes,
        sourceName:
            'memory:cvhere-scan:${DateTime.now().microsecondsSinceEpoch}',
        passwordProvider: () => null,
        firstAttemptByEmptyPassword: true,
        useProgressiveLoading: false,
        allowDataOwnershipTransfer: false,
      );
      if (cancellationToken?.isCancelled ?? false) {
        await document.dispose();
        cancellationToken!.throwIfCancelled();
      }
      return _PdfrxPdfParserSession(document);
    } on PdfPasswordException catch (error) {
      // PDFium on Windows may report any open failure as a password failure.
      // The trailer's /Encrypt entry keeps malformed files distinct there.
      if (_containsAscii(bytes, '/Encrypt')) {
        throw PdfParserException(
          PdfParserFailure.encrypted,
          'The PDF requires decryption.',
          error,
        );
      }
      throw PdfParserException(
        PdfParserFailure.malformed,
        'PDFium could not parse the document.',
        error,
      );
    } on PdfException catch (error) {
      if (error.errorCode == 4 || _containsAscii(bytes, '/Encrypt')) {
        throw PdfParserException(
          PdfParserFailure.encrypted,
          'The PDF requires decryption.',
          error,
        );
      }
      throw PdfParserException(
        PdfParserFailure.malformed,
        'PDFium could not parse the document.',
        error,
      );
    }
  }

  bool _containsAscii(Uint8List bytes, String marker) {
    final pattern = marker.codeUnits;
    if (pattern.length > bytes.length) {
      return false;
    }
    for (var offset = 0; offset <= bytes.length - pattern.length; offset++) {
      var matches = true;
      for (var index = 0; index < pattern.length; index++) {
        if (bytes[offset + index] != pattern[index]) {
          matches = false;
          break;
        }
      }
      if (matches) {
        return true;
      }
    }
    return false;
  }
}

class _PdfrxPdfParserSession implements PdfParserSession {
  _PdfrxPdfParserSession(this._document);

  final PdfDocument _document;
  bool _isDisposed = false;

  @override
  bool get isEncrypted => _document.isEncrypted;

  @override
  int get pageCount => _document.pages.length;

  @override
  Future<String> extractText({
    PdfScanCancellationToken? cancellationToken,
  }) async {
    final buffer = StringBuffer();
    for (final page in _document.pages) {
      cancellationToken?.throwIfCancelled();
      try {
        final pageText = await page.loadText();
        final text = pageText?.fullText.trim();
        if (text != null && text.isNotEmpty) {
          if (buffer.isNotEmpty) {
            buffer.writeln();
          }
          buffer.write(text);
        }
      } on PdfException {
        // Image-only and partially malformed text layers should not prevent
        // rendering. The likeness result will remain uncertain when no usable
        // text can be extracted.
      }
    }
    cancellationToken?.throwIfCancelled();
    return buffer.toString();
  }

  @override
  Future<bool> hasRenderablePage({
    PdfScanCancellationToken? cancellationToken,
  }) async {
    for (final page in _document.pages) {
      cancellationToken?.throwIfCancelled();
      if (!page.width.isFinite ||
          !page.height.isFinite ||
          page.width <= 0 ||
          page.height <= 0) {
        continue;
      }

      const targetWidth = 72;
      final targetHeight =
          (targetWidth * page.height / page.width).round().clamp(1, 120);
      PdfImage? renderedPage;
      try {
        renderedPage = await page.render(
          width: targetWidth,
          height: targetHeight,
          backgroundColor: 0xffffffff,
        );
        if (renderedPage != null && renderedPage.pixels.isNotEmpty) {
          return true;
        }
      } on PdfException {
        // Try another page before declaring that the document cannot render.
      } finally {
        renderedPage?.dispose();
      }
    }
    cancellationToken?.throwIfCancelled();
    return false;
  }

  @override
  Future<void> dispose() async {
    if (_isDisposed) {
      return;
    }
    _isDisposed = true;
    await _document.dispose();
  }
}
