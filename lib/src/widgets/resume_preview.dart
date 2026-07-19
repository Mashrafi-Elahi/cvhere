import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../app_theme.dart';
import '../models/resume_draft.dart';
import '../services/document_service.dart';

typedef ResumePdfGenerator = Future<Uint8List> Function(ResumeDraft draft);
typedef ResumePdfPreviewBuilder = Widget Function(
  BuildContext context,
  Uint8List bytes,
  int generation,
);

class ResumePreview extends StatefulWidget {
  const ResumePreview({
    required this.draft,
    this.debounce = const Duration(milliseconds: 400),
    this.generator = DocumentService.buildResume,
    this.previewBuilder,
    super.key,
  });

  final ResumeDraft draft;
  final Duration debounce;
  final ResumePdfGenerator generator;
  final ResumePdfPreviewBuilder? previewBuilder;

  @override
  State<ResumePreview> createState() => _ResumePreviewState();
}

class _ResumePreviewState extends State<ResumePreview> {
  Timer? _debounce;
  Uint8List? _lastSuccessfulPdf;
  Object? _generationError;
  var _isGenerating = true;
  var _generationId = 0;
  var _successfulGenerationId = 0;

  @override
  void initState() {
    super.initState();
    _queueGeneration(immediately: true);
  }

  @override
  void didUpdateWidget(covariant ResumePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.draft != oldWidget.draft) {
      _queueGeneration();
    }
  }

  @override
  void dispose() {
    _generationId++;
    _debounce?.cancel();
    super.dispose();
  }

  void _queueGeneration({bool immediately = false}) {
    final int requestedGeneration = ++_generationId;
    final ResumeDraft requestedDraft = widget.draft;
    _debounce?.cancel();
    if (mounted) {
      setState(() {
        _isGenerating = true;
        _generationError = null;
      });
    }
    _debounce = Timer(
      immediately ? Duration.zero : widget.debounce,
      () => _generate(requestedGeneration, requestedDraft),
    );
  }

  Future<void> _generate(
    int requestedGeneration,
    ResumeDraft requestedDraft,
  ) async {
    try {
      final Uint8List bytes = await widget.generator(requestedDraft);
      if (!mounted || requestedGeneration != _generationId) return;
      setState(() {
        _lastSuccessfulPdf = bytes;
        _successfulGenerationId = requestedGeneration;
        _isGenerating = false;
        _generationError = null;
      });
    } catch (error) {
      if (!mounted || requestedGeneration != _generationId) return;
      setState(() {
        _isGenerating = false;
        _generationError = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return SizedBox(
          width: constraints.hasBoundedWidth ? null : 520,
          height: constraints.hasBoundedHeight ? null : 680,
          child: _buildPreviewSurface(context),
        );
      },
    );
  }

  Widget _buildPreviewSurface(BuildContext context) {
    final Uint8List? pdfBytes = _lastSuccessfulPdf;
    final int successfulGeneration = _successfulGenerationId;
    final Widget documentPreview;
    if (pdfBytes == null) {
      documentPreview = const _PreviewPlaceholder();
    } else if (widget.previewBuilder
        case final ResumePdfPreviewBuilder builder) {
      documentPreview = KeyedSubtree(
        key: ValueKey<int>(successfulGeneration),
        child: builder(context, pdfBytes, successfulGeneration),
      );
    } else {
      documentPreview = PdfPreview(
        key: ValueKey<int>(successfulGeneration),
        build: (_) async => pdfBytes,
        allowPrinting: false,
        allowSharing: false,
        canChangePageFormat: false,
        canChangeOrientation: false,
        canDebug: false,
        useActions: false,
        maxPageWidth: 520,
        padding: EdgeInsets.zero,
        previewPageMargin: const EdgeInsets.all(6),
        scrollViewDecoration: const BoxDecoration(
          color: Color(0xFFF2EFE8),
        ),
        pdfPreviewPageDecoration: const BoxDecoration(
          color: AppColors.white,
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Color(0x160F1B2D),
              blurRadius: 14,
              offset: Offset(0, 4),
            ),
          ],
        ),
        onError: (BuildContext context, Object error) {
          return const _PreviewError(
            message: 'The PDF could not be displayed.',
          );
        },
      );
    }
    return Semantics(
      label: 'Live PDF preview',
      child: Container(
        color: const Color(0xFFF2EFE8),
        padding: const EdgeInsets.all(10),
        child: Stack(
          children: <Widget>[
            Positioned.fill(child: documentPreview),
            if (_isGenerating)
              const Positioned(
                top: 8,
                left: 8,
                right: 8,
                child: _PreviewStatus(label: 'Updating preview…'),
              ),
            if (_generationError != null)
              const Positioned(
                left: 8,
                right: 8,
                bottom: 8,
                child: _PreviewError(
                  message:
                      'Could not refresh the PDF. Your last preview is kept.',
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PreviewPlaceholder extends StatelessWidget {
  const _PreviewPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: _PreviewStatus(label: 'Generating PDF preview…'),
    );
  }
}

class _PreviewStatus extends StatelessWidget {
  const _PreviewStatus({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 220),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(99),
        boxShadow: const <BoxShadow>[
          BoxShadow(color: Color(0x120F1B2D), blurRadius: 8),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const SizedBox(
              height: 12,
              width: 12,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewError extends StatelessWidget {
  const _PreviewError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7E7),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFF6C76D)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.ink, fontSize: 11),
        ),
      ),
    );
  }
}
