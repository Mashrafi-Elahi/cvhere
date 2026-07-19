import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

Widget buildPdfDocumentRenderer({
  required String sourceName,
  required Uint8List? bytes,
  required Uri? uri,
  required bool compact,
  required ValueChanged<bool> onLoadFinished,
}) {
  return _BrowserPdfRenderer(
    sourceName: sourceName,
    bytes: bytes,
    uri: uri,
    onLoadFinished: onLoadFinished,
  );
}

class _BrowserPdfRenderer extends StatefulWidget {
  const _BrowserPdfRenderer({
    required this.sourceName,
    required this.bytes,
    required this.uri,
    required this.onLoadFinished,
  });

  final String sourceName;
  final Uint8List? bytes;
  final Uri? uri;
  final ValueChanged<bool> onLoadFinished;

  @override
  State<_BrowserPdfRenderer> createState() => _BrowserPdfRendererState();
}

class _BrowserPdfRendererState extends State<_BrowserPdfRenderer> {
  static int _nextViewId = 0;

  late String _viewType;
  String? _objectUrl;
  web.HTMLIFrameElement? _frame;
  web.EventListener? _loadListener;
  web.EventListener? _errorListener;

  @override
  void initState() {
    super.initState();
    _registerFrame();
  }

  @override
  void didUpdateWidget(covariant _BrowserPdfRenderer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sourceName != widget.sourceName ||
        oldWidget.uri != widget.uri ||
        !identical(oldWidget.bytes, widget.bytes)) {
      _releaseFrame();
      _registerFrame();
    }
  }

  void _registerFrame() {
    final String url = _pdfUrl();
    final web.HTMLIFrameElement frame = web.HTMLIFrameElement()
      ..title = 'PDF document viewer'
      ..loading = 'eager'
      ..referrerPolicy = 'no-referrer'
      ..allow = 'fullscreen'
      ..allowFullscreen = true
      ..frameBorder = '0'
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.border = '0'
      ..style.backgroundColor = '#e7eaf0';

    _loadListener = ((web.Event _) {
      widget.onLoadFinished(true);
    }).toJS;
    _errorListener = ((web.Event _) {
      widget.onLoadFinished(false);
    }).toJS;
    frame
      ..addEventListener('load', _loadListener)
      ..addEventListener('error', _errorListener)
      ..src = url;

    _frame = frame;
    _viewType = 'cvhere-pdf-${_nextViewId++}';
    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (_) => frame,
    );
  }

  String _pdfUrl() {
    if (widget.bytes case final Uint8List bytes) {
      final web.Blob blob = web.Blob(
        <web.BlobPart>[bytes.toJS].toJS,
        web.BlobPropertyBag(type: 'application/pdf'),
      );
      return _objectUrl = web.URL.createObjectURL(blob);
    }
    return widget.uri!.toString();
  }

  void _releaseFrame() {
    final web.HTMLIFrameElement? frame = _frame;
    if (frame != null) {
      frame
        ..removeEventListener('load', _loadListener)
        ..removeEventListener('error', _errorListener)
        ..src = 'about:blank';
    }
    if (_objectUrl case final String url) {
      web.URL.revokeObjectURL(url);
    }
    _frame = null;
    _objectUrl = null;
    _loadListener = null;
    _errorListener = null;
  }

  @override
  void dispose() {
    _releaseFrame();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFE7EAF0),
      child: HtmlElementView(
        key: ValueKey<String>(_viewType),
        viewType: _viewType,
      ),
    );
  }
}
