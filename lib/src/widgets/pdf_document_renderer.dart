import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

Widget buildPdfDocumentRenderer({
  required String sourceName,
  required Uint8List? bytes,
  required Uri? uri,
  required bool compact,
  required ValueChanged<bool> onLoadFinished,
}) {
  final PdfViewerParams params = PdfViewerParams(
    margin: compact ? 8 : 18,
    backgroundColor: const Color(0xFFE7EAF0),
    onDocumentLoadFinished: (_, bool succeeded) {
      onLoadFinished(succeeded);
    },
  );
  if (bytes case final Uint8List data) {
    return PdfViewer.data(
      data,
      key: ValueKey<String>('pdf-bytes-$sourceName'),
      sourceName: sourceName,
      firstAttemptByEmptyPassword: false,
      params: params,
    );
  }
  return PdfViewer.uri(
    uri!,
    key: ValueKey<String>('pdf-uri-$sourceName'),
    firstAttemptByEmptyPassword: false,
    params: params,
  );
}
