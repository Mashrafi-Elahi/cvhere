import 'dart:typed_data';

const int maxResumePdfBytes = 5 * 1024 * 1024;
const int maxCvPdfBytes = 10 * 1024 * 1024;
const int maxHostedPdfBytes = maxResumePdfBytes;
const int maxHostedPdfPages = 10;

enum PdfScanStage {
  readingFile,
  verifyingPdf,
  checkingPages,
  extractingResumeText,
  runningSafetyCheck,
  preparingPreview,
  readyToPublish,
}

extension PdfScanStageDetails on PdfScanStage {
  String get label => switch (this) {
        PdfScanStage.readingFile => 'Reading file',
        PdfScanStage.verifyingPdf => 'Verifying PDF',
        PdfScanStage.checkingPages => 'Checking pages',
        PdfScanStage.extractingResumeText => 'Extracting resume text',
        PdfScanStage.runningSafetyCheck => 'Running basic safety check',
        PdfScanStage.preparingPreview => 'Preparing preview',
        PdfScanStage.readyToPublish => 'Ready to publish',
      };

  double get progress => switch (this) {
        PdfScanStage.readingFile => 0.08,
        PdfScanStage.verifyingPdf => 0.22,
        PdfScanStage.checkingPages => 0.38,
        PdfScanStage.extractingResumeText => 0.56,
        PdfScanStage.runningSafetyCheck => 0.72,
        PdfScanStage.preparingPreview => 0.88,
        PdfScanStage.readyToPublish => 1,
      };
}

class PdfScanProgress {
  const PdfScanProgress(this.stage);

  final PdfScanStage stage;

  String get label => stage.label;
  double get progress => stage.progress;
}

enum ResumeLikenessDecision { likelyResume, uncertain, unlikelyResume }

class ResumeLikenessResult {
  ResumeLikenessResult({
    required this.decision,
    required List<String> reasons,
    required List<String> matchedCategories,
  })  : reasons = List.unmodifiable(reasons),
        matchedCategories = List.unmodifiable(matchedCategories);

  final ResumeLikenessDecision decision;
  final List<String> reasons;
  final List<String> matchedCategories;
}

enum PdfValidationFailure {
  emptyFile,
  unsupportedFileExtension,
  unsupportedMimeType,
  fileTooLarge,
  invalidSignature,
  malformedPdf,
  encryptedPdf,
  noPages,
  tooManyPages,
  noRenderablePage,
}

class PdfValidationException implements Exception {
  const PdfValidationException(this.failure, this.message, [this.cause]);

  final PdfValidationFailure failure;
  final String message;
  final Object? cause;

  @override
  String toString() => 'PdfValidationException($failure): $message';
}

class PdfScanCancelledException implements Exception {
  const PdfScanCancelledException();

  @override
  String toString() => 'PDF scan cancelled';
}

class PdfScanCancellationToken {
  bool _isCancelled = false;

  bool get isCancelled => _isCancelled;

  void cancel() {
    _isCancelled = true;
  }

  void throwIfCancelled() {
    if (_isCancelled) {
      throw const PdfScanCancelledException();
    }
  }
}

class PdfUploadCandidate {
  PdfUploadCandidate({
    required this.fileName,
    required Uint8List bytes,
    this.mimeType,
  }) : _bytes = Uint8List.fromList(bytes);

  final String fileName;
  final String? mimeType;
  final Uint8List _bytes;

  int get byteLength => _bytes.lengthInBytes;
  Uint8List get bytes => Uint8List.fromList(_bytes);
}

enum PdfParserFailure { malformed, encrypted }

class PdfParserException implements Exception {
  const PdfParserException(this.failure, this.message, [this.cause]);

  final PdfParserFailure failure;
  final String message;
  final Object? cause;

  @override
  String toString() => 'PdfParserException($failure): $message';
}

abstract interface class PdfDocumentParser {
  Future<PdfParserSession> open(
    Uint8List bytes, {
    required String sourceName,
    PdfScanCancellationToken? cancellationToken,
  });
}

abstract interface class PdfParserSession {
  bool get isEncrypted;
  int get pageCount;

  Future<String> extractText({
    PdfScanCancellationToken? cancellationToken,
  });

  Future<bool> hasRenderablePage({
    PdfScanCancellationToken? cancellationToken,
  });

  Future<void> dispose();
}

class PdfScanResult {
  PdfScanResult({
    required this.fileSize,
    required this.pageCount,
    required this.resumeDecision,
    required List<String> reasons,
    required List<String> safetyWarnings,
  })  : reasons = List.unmodifiable(reasons),
        safetyWarnings = List.unmodifiable(safetyWarnings);

  factory PdfScanResult.fromJson(Map<String, Object?> json) {
    final fileSize = json['fileSize'];
    final pageCount = json['pageCount'];
    final decisionName = json['resumeDecision'];
    if (fileSize is! int || fileSize < 0) {
      throw const FormatException('fileSize must be a non-negative integer.');
    }
    if (pageCount is! int || pageCount < 1) {
      throw const FormatException('pageCount must be a positive integer.');
    }
    if (decisionName is! String) {
      throw const FormatException('resumeDecision must be a string.');
    }

    final decision = ResumeLikenessDecision.values
        .where((value) => value.name == decisionName)
        .firstOrNull;
    if (decision == null) {
      throw FormatException('Unknown resumeDecision: $decisionName');
    }

    return PdfScanResult(
      fileSize: fileSize,
      pageCount: pageCount,
      resumeDecision: decision,
      reasons: _readStringList(json['reasons'], 'reasons'),
      safetyWarnings: _readStringList(
        json['safetyWarnings'],
        'safetyWarnings',
      ),
    );
  }

  final int fileSize;
  final int pageCount;
  final ResumeLikenessDecision resumeDecision;
  final List<String> reasons;
  final List<String> safetyWarnings;

  bool get canPublishAutomatically =>
      resumeDecision == ResumeLikenessDecision.likelyResume;

  bool get requiresOwnerConfirmation =>
      resumeDecision == ResumeLikenessDecision.uncertain;

  bool get requiresManualReview =>
      resumeDecision == ResumeLikenessDecision.unlikelyResume;

  Map<String, Object?> toJson() => <String, Object?>{
        'fileSize': fileSize,
        'pageCount': pageCount,
        'resumeDecision': resumeDecision.name,
        'reasons': List<String>.of(reasons),
        'safetyWarnings': List<String>.of(safetyWarnings),
      };

  static List<String> _readStringList(Object? value, String fieldName) {
    if (value is! List || value.any((item) => item is! String)) {
      throw FormatException('$fieldName must be a list of strings.');
    }
    return List<String>.unmodifiable(value.cast<String>());
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull {
    final iterator = this.iterator;
    return iterator.moveNext() ? iterator.current : null;
  }
}
