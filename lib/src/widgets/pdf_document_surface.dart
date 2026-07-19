import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../app_theme.dart';
import '../hosting/host_models.dart';

class PdfDocumentSurface extends StatefulWidget {
  const PdfDocumentSurface({
    required this.sourceName,
    this.bytes,
    this.uri,
    this.onLoaded,
    this.onFailed,
    this.compact = false,
    super.key,
  }) : assert(bytes != null || uri != null);

  factory PdfDocumentSurface.fromPublicCv({
    required PublicCvRecord cv,
    VoidCallback? onLoaded,
    VoidCallback? onFailed,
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
      compact: compact,
    );
  }

  final String sourceName;
  final Uint8List? bytes;
  final Uri? uri;
  final VoidCallback? onLoaded;
  final VoidCallback? onFailed;
  final bool compact;

  @override
  State<PdfDocumentSurface> createState() => _PdfDocumentSurfaceState();
}

class _PdfDocumentSurfaceState extends State<PdfDocumentSurface> {
  bool _loaded = false;
  bool _failed = false;

  @override
  void didUpdateWidget(covariant PdfDocumentSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sourceName != widget.sourceName ||
        oldWidget.uri != widget.uri ||
        !identical(oldWidget.bytes, widget.bytes)) {
      _loaded = false;
      _failed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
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
                  onPressed: () => setState(() {
                    _failed = false;
                    _loaded = false;
                  }),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final PdfViewerParams params = PdfViewerParams(
      margin: widget.compact ? 8 : 18,
      backgroundColor: const Color(0xFFE7EAF0),
      onDocumentLoadFinished: (_, bool succeeded) {
        if (!mounted) return;
        if (succeeded && !_loaded) {
          setState(() => _loaded = true);
          widget.onLoaded?.call();
        } else if (!succeeded) {
          setState(() => _failed = true);
          widget.onFailed?.call();
        }
      },
    );
    if (widget.bytes case final Uint8List bytes) {
      return PdfViewer.data(
        bytes,
        key: ValueKey<String>('pdf-bytes-${widget.sourceName}'),
        sourceName: widget.sourceName,
        firstAttemptByEmptyPassword: false,
        params: params,
      );
    }
    return PdfViewer.uri(
      widget.uri!,
      key: ValueKey<String>('pdf-uri-${widget.sourceName}'),
      firstAttemptByEmptyPassword: false,
      params: params,
    );
  }
}
