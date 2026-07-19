import 'dart:typed_data';

import 'pdf_scan_models.dart';
import 'resume_likeness_scanner.dart';

typedef PdfScanProgressCallback = void Function(PdfScanProgress progress);

class LocalPdfScanner {
  const LocalPdfScanner({
    required this.parser,
    this.likenessScanner = const ResumeLikenessScanner(),
  });

  static const Set<String> _acceptedMimeTypes = {
    'application/pdf',
    'application/x-pdf',
  };
  static const Set<String> _genericMimeTypes = {
    'application/octet-stream',
    'binary/octet-stream',
  };

  final PdfDocumentParser parser;
  final ResumeLikenessScanner likenessScanner;

  Future<PdfScanResult> scan(
    PdfUploadCandidate candidate, {
    PdfScanCancellationToken? cancellationToken,
    PdfScanProgressCallback? onProgress,
    int maximumBytes = maxHostedPdfBytes,
  }) async {
    final token = cancellationToken ?? PdfScanCancellationToken();
    PdfParserSession? session;

    void emit(PdfScanStage stage) {
      token.throwIfCancelled();
      onProgress?.call(PdfScanProgress(stage));
      token.throwIfCancelled();
    }

    try {
      emit(PdfScanStage.readingFile);
      if (candidate.byteLength == 0) {
        throw const PdfValidationException(
          PdfValidationFailure.emptyFile,
          'The selected file is empty.',
        );
      }
      if (candidate.byteLength > maximumBytes) {
        throw PdfValidationException(
          PdfValidationFailure.fileTooLarge,
          'The PDF must be ${maximumBytes ~/ (1024 * 1024)} MB or smaller.',
        );
      }

      final bytes = candidate.bytes;
      emit(PdfScanStage.verifyingPdf);
      _validateName(candidate.fileName);
      _validateMimeType(candidate.mimeType);
      _validateSignature(bytes);

      try {
        session = await parser.open(
          bytes,
          sourceName: candidate.fileName,
          cancellationToken: token,
        );
      } on PdfParserException catch (error) {
        throw _validationExceptionForParserError(error);
      }
      token.throwIfCancelled();

      emit(PdfScanStage.checkingPages);
      if (session.isEncrypted) {
        throw const PdfValidationException(
          PdfValidationFailure.encryptedPdf,
          'Password-protected or encrypted PDFs are not supported yet.',
        );
      }
      if (session.pageCount < 1) {
        throw const PdfValidationException(
          PdfValidationFailure.noPages,
          'The PDF does not contain a page.',
        );
      }
      if (session.pageCount > maxHostedPdfPages) {
        throw const PdfValidationException(
          PdfValidationFailure.tooManyPages,
          'The PDF must contain 10 pages or fewer.',
        );
      }

      emit(PdfScanStage.extractingResumeText);
      final extractedText = await session.extractText(
        cancellationToken: token,
      );
      token.throwIfCancelled();
      final likeness = likenessScanner.scan(extractedText);

      emit(PdfScanStage.runningSafetyCheck);
      final safetyWarnings = BasicPdfSafetyInspector.inspect(
        bytes,
        cancellationToken: token,
      );

      emit(PdfScanStage.preparingPreview);
      final hasRenderablePage = await session.hasRenderablePage(
        cancellationToken: token,
      );
      token.throwIfCancelled();
      if (!hasRenderablePage) {
        throw const PdfValidationException(
          PdfValidationFailure.noRenderablePage,
          'No page in this PDF could be rendered.',
        );
      }

      emit(PdfScanStage.readyToPublish);
      return PdfScanResult(
        fileSize: candidate.byteLength,
        pageCount: session.pageCount,
        resumeDecision: likeness.decision,
        reasons: likeness.reasons,
        safetyWarnings: safetyWarnings,
      );
    } on PdfParserException catch (error) {
      throw _validationExceptionForParserError(error);
    } finally {
      if (session != null) {
        try {
          await session.dispose();
        } on Object {
          // Validation has already completed or failed. A disposal failure must
          // not overwrite the useful result shown to the owner.
        }
      }
    }
  }

  void _validateName(String fileName) {
    final normalized = fileName.trim().toLowerCase();
    if (normalized.length <= 4 || !normalized.endsWith('.pdf')) {
      throw const PdfValidationException(
        PdfValidationFailure.unsupportedFileExtension,
        'Select a file with a .pdf extension.',
      );
    }
  }

  void _validateMimeType(String? mimeType) {
    final normalized = mimeType?.split(';').first.trim().toLowerCase();
    if (normalized == null ||
        normalized.isEmpty ||
        _genericMimeTypes.contains(normalized)) {
      return;
    }
    if (!_acceptedMimeTypes.contains(normalized)) {
      throw const PdfValidationException(
        PdfValidationFailure.unsupportedMimeType,
        'The selected file is not reported as a PDF.',
      );
    }
  }

  void _validateSignature(Uint8List bytes) {
    const signature = [0x25, 0x50, 0x44, 0x46, 0x2d]; // %PDF-
    if (bytes.length < signature.length) {
      throw const PdfValidationException(
        PdfValidationFailure.invalidSignature,
        'The file does not have a valid PDF signature.',
      );
    }
    for (var index = 0; index < signature.length; index++) {
      if (bytes[index] != signature[index]) {
        throw const PdfValidationException(
          PdfValidationFailure.invalidSignature,
          'The file does not have a valid PDF signature.',
        );
      }
    }
  }

  PdfValidationException _validationExceptionForParserError(
    PdfParserException error,
  ) =>
      switch (error.failure) {
        PdfParserFailure.encrypted => PdfValidationException(
            PdfValidationFailure.encryptedPdf,
            'Password-protected or encrypted PDFs are not supported yet.',
            error,
          ),
        PdfParserFailure.malformed => PdfValidationException(
            PdfValidationFailure.malformedPdf,
            'The file could not be parsed as a valid PDF.',
            error,
          ),
      };
}

class BasicPdfSafetyInspector {
  const BasicPdfSafetyInspector._();

  static List<String> inspect(
    Uint8List bytes, {
    PdfScanCancellationToken? cancellationToken,
  }) {
    final warnings = <String>[];
    if (_containsAscii(
          bytes,
          '/JavaScript',
          cancellationToken: cancellationToken,
        ) ||
        _containsAscii(bytes, '/JS', cancellationToken: cancellationToken) ||
        _containsAscii(
          bytes,
          '/OpenAction',
          cancellationToken: cancellationToken,
        ) ||
        _containsAscii(bytes, '/AA', cancellationToken: cancellationToken)) {
      warnings.add(
        'The PDF declares an automatic action or script. CVHere will not execute it.',
      );
    }
    if (_containsAscii(
          bytes,
          '/EmbeddedFile',
          cancellationToken: cancellationToken,
        ) ||
        _containsAscii(
          bytes,
          '/Launch',
          cancellationToken: cancellationToken,
        )) {
      warnings.add(
        'The PDF declares an embedded file or launch action. CVHere will not open it.',
      );
    }
    if (_containsAscii(
      bytes,
      '/RichMedia',
      cancellationToken: cancellationToken,
    )) {
      warnings.add(
        'The PDF declares rich media. CVHere will display only the document pages.',
      );
    }
    return List.unmodifiable(warnings);
  }

  static bool _containsAscii(
    Uint8List bytes,
    String marker, {
    PdfScanCancellationToken? cancellationToken,
  }) {
    final pattern = marker.codeUnits;
    if (pattern.length > bytes.length) {
      return false;
    }
    for (var offset = 0; offset <= bytes.length - pattern.length; offset++) {
      if (offset % 4096 == 0) cancellationToken?.throwIfCancelled();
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
