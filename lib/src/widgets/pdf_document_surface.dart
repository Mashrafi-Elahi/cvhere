import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../hosting/host_models.dart';
import 'pdf_document_renderer.dart'
    if (dart.library.js_interop) 'pdf_document_renderer_web.dart' as renderer;

class PdfDocumentSurface extends StatefulWidget {
  const PdfDocumentSurface({
    required this.sourceName,
    this.bytes,
    this.uri,
    this.onLoaded,
    this.onFailed,
    this.onOpenExternally,
    this.failureFallback,
    this.compact = false,
    super.key,
  }) : assert(bytes != null || uri != null);

  factory PdfDocumentSurface.fromPublicCv({
    required PublicCvRecord cv,
    VoidCallback? onLoaded,
    VoidCallback? onFailed,
    VoidCallback? onOpenExternally,
    Widget? failureFallback,
    bool compact = false,
    Key? key,
  }) {
    return PdfDocumentSurface(
      key: key,
      sourceName:
          'public-${cv.username}-${cv.updatedAt?.millisecondsSinceEpoch}',
      bytes: cv.pdfBytes,
      uri: cv.signedPdfUri,
      onLoaded: onLoaded,
      onFailed: onFailed,
      onOpenExternally: onOpenExternally,
      failureFallback: failureFallback,
      compact: compact,
    );
  }

  final String sourceName;
  final Uint8List? bytes;
  final Uri? uri;
  final VoidCallback? onLoaded;
  final VoidCallback? onFailed;
  final VoidCallback? onOpenExternally;
  final Widget? failureFallback;
  final bool compact;

  @override
  State<PdfDocumentSurface> createState() => _PdfDocumentSurfaceState();
}

class _PdfDocumentSurfaceState extends State<PdfDocumentSurface> {
  bool _loaded = false;
  bool _failed = false;
  Timer? _fallbackTimer;

  @override
  void initState() {
    super.initState();
    _scheduleFallback();
  }

  @override
  void didUpdateWidget(covariant PdfDocumentSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sourceName != widget.sourceName ||
        oldWidget.uri != widget.uri ||
        !identical(oldWidget.bytes, widget.bytes)) {
      _loaded = false;
      _failed = false;
      _scheduleFallback();
    }
  }

  @override
  void dispose() {
    _fallbackTimer?.cancel();
    super.dispose();
  }

  void _scheduleFallback() {
    _fallbackTimer?.cancel();
    final timeout = widget.failureFallback == null
        ? const Duration(seconds: 8)
        : const Duration(seconds: 3);
    _fallbackTimer = Timer(timeout, () {
      if (!mounted || _loaded || _failed) return;
      setState(() => _failed = true);
      widget.onFailed?.call();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      if (widget.failureFallback case final Widget fallback) {
        return fallback;
      }
      return ColoredBox(
        color: const Color(0xFFF1F3F7),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(
                  Icons.broken_image_outlined,
                  color: AppColors.slate,
                  size: 34,
                ),
                const SizedBox(height: 12),
                const Text(
                  'The PDF preview could not be rendered.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _failed = false;
                      _loaded = false;
                    });
                    _scheduleFallback();
                  },
                  child: const Text('Retry'),
                ),
                if (widget.onOpenExternally != null) ...<Widget>[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: widget.onOpenExternally,
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: const Text('Open or download PDF'),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return renderer.buildPdfDocumentRenderer(
      sourceName: widget.sourceName,
      bytes: widget.bytes,
      uri: widget.uri,
      compact: widget.compact,
      onLoadFinished: (bool succeeded) {
        if (!mounted) return;
        if (succeeded && !_loaded) {
          _fallbackTimer?.cancel();
          setState(() => _loaded = true);
          widget.onLoaded?.call();
        } else if (!succeeded) {
          _fallbackTimer?.cancel();
          setState(() => _failed = true);
          widget.onFailed?.call();
        }
      },
    );
  }
}
