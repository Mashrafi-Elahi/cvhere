import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../app_theme.dart';
import '../models/resume_draft.dart';
import '../services/document_service.dart';

class ResumePreview extends StatefulWidget {
  const ResumePreview({
    required this.draft,
    this.debounce = const Duration(milliseconds: 400),
    super.key,
  });

  final ResumeDraft draft;
  final Duration debounce;

  @override
  State<ResumePreview> createState() => _ResumePreviewState();
}

class _ResumePreviewState extends State<ResumePreview> {
  Timer? _debounce;
  Uint8List? _lastSuccessfulPdf;
  Object? _generationError;
  var _isGenerating = true;
  var _generationId = 0;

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
    _debounce?.cancel();
    if (mounted) {
      setState(() {
        _isGenerating = true;
        _generationError = null;
      });
    }
    _debounce = Timer(
      immediately ? Duration.zero : widget.debounce,
      () => _generate(requestedGeneration),
    );
  }

  Future<void> _generate(int requestedGeneration) async {
    try {
      final Uint8List bytes = await DocumentService.buildResume(widget.draft);
      if (!mounted || requestedGeneration != _generationId) return;
      setState(() {
        _lastSuccessfulPdf = bytes;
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

  Future<Uint8List> _buildCachedPdf(_) async {
    return _lastSuccessfulPdf!;
  }

  @override
  Widget build(BuildContext context) {
    final Uint8List? pdfBytes = _lastSuccessfulPdf;
    return Semantics(
      label: 'Live PDF preview',
      child: Container(
        color: const Color(0xFFF2EFE8),
        padding: const EdgeInsets.all(10),
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: pdfBytes == null
                  ? const _PreviewPlaceholder()
                  : PdfPreview(
                      build: _buildCachedPdf,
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
                    ),
            ),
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
    return DecoratedBox(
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
            Text(
              label,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 11,
                fontWeight: FontWeight.w700,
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
