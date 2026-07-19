import 'package:file_saver/file_saver.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'host_models.dart';

enum LinkActionOutcome { completed, cancelled, unsupported }

class LinkActions {
  LinkActions._();

  static Uri withSource(Uri url, String source) {
    return url.replace(
      queryParameters: <String, String>{
        ...url.queryParameters,
        'source': source,
      },
    );
  }

  static Future<LinkActionOutcome> copy(String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    return LinkActionOutcome.completed;
  }

  static Future<LinkActionOutcome> open(Uri uri) async {
    final bool launched = await launchUrl(
      uri,
      mode: LaunchMode.platformDefault,
      webOnlyWindowName: '_blank',
    );
    return launched
        ? LinkActionOutcome.completed
        : LinkActionOutcome.unsupported;
  }

  static Future<LinkActionOutcome> shareLink(
    Uri url, {
    String source = 'cvhere',
    String? subject,
  }) async {
    final Uri tracked = withSource(url, source);
    final ShareResult result = await SharePlus.instance.share(
      ShareParams(
        uri: tracked,
        subject: subject ?? 'My CV on CVHere',
      ),
    );
    return switch (result.status) {
      ShareResultStatus.success => LinkActionOutcome.completed,
      ShareResultStatus.dismissed => LinkActionOutcome.cancelled,
      ShareResultStatus.unavailable => LinkActionOutcome.unsupported,
    };
  }

  static Future<LinkActionOutcome> whatsapp(
    Uri url, {
    String documentLabel = 'CV',
  }) {
    final Uri tracked = withSource(url, 'whatsapp');
    return open(
      Uri.https(
        'wa.me',
        '/',
        <String, String>{
          'text': 'Here is my $documentLabel: $tracked',
        },
      ),
    );
  }

  static Future<LinkActionOutcome> email(
    Uri url, {
    String documentLabel = 'CV',
  }) {
    final Uri tracked = withSource(url, 'email');
    return open(
      Uri(
        scheme: 'mailto',
        queryParameters: <String, String>{
          'subject': 'My $documentLabel',
          'body': 'Here is my $documentLabel: $tracked',
        },
      ),
    );
  }

  static Future<LinkActionOutcome> linkedin(Uri url) {
    final Uri tracked = withSource(url, 'linkedin');
    return open(
      Uri.https(
        'www.linkedin.com',
        '/sharing/share-offsite/',
        <String, String>{'url': tracked.toString()},
      ),
    );
  }

  static Future<LinkActionOutcome> facebook(Uri url) {
    final Uri tracked = withSource(url, 'facebook');
    return open(
      Uri.https(
        'www.facebook.com',
        '/sharer/sharer.php',
        <String, String>{'u': tracked.toString()},
      ),
    );
  }

  static Future<Uint8List> loadPdfBytes(PublicCvRecord cv) async {
    if (cv.pdfBytes case final Uint8List bytes) {
      return Uint8List.fromList(bytes);
    }
    final Uri? uri = cv.signedPdfUri;
    if (uri == null) {
      throw HostingException(
        'No PDF is available for this ${cv.documentKind.label}.',
      );
    }
    final http.Response response = await http.get(uri);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HostingException(
        'The PDF download failed (${response.statusCode}).',
      );
    }
    final String contentType =
        response.headers['content-type']?.toLowerCase() ?? '';
    if (!contentType.contains('application/pdf') &&
        !_hasPdfSignature(response.bodyBytes)) {
      throw const HostingException(
        'The server did not return a valid PDF.',
      );
    }
    return response.bodyBytes;
  }

  static Future<LinkActionOutcome> downloadPdf(
    PublicCvRecord cv, {
    String? filename,
  }) async {
    final Uint8List bytes = await loadPdfBytes(cv);
    final String safeName = _safeName(
      filename ?? '${cv.username}-${cv.documentKind.storageValue}',
    );
    final String? path = await FileSaver.instance.saveAs(
      name: safeName,
      bytes: bytes,
      fileExtension: 'pdf',
      mimeType: MimeType.pdf,
    );
    return path == null
        ? LinkActionOutcome.cancelled
        : LinkActionOutcome.completed;
  }

  static Future<LinkActionOutcome> printPdf(PublicCvRecord cv) async {
    final PrintingInfo info = await Printing.info();
    if (!info.canPrint) return LinkActionOutcome.unsupported;
    final Uint8List bytes = await loadPdfBytes(cv);
    final bool completed = await Printing.layoutPdf(
      name: '${_safeName(cv.username)}-${cv.documentKind.storageValue}.pdf',
      onLayout: (_) async => bytes,
    );
    return completed
        ? LinkActionOutcome.completed
        : LinkActionOutcome.cancelled;
  }

  static Future<LinkActionOutcome> sharePdf(PublicCvRecord cv) async {
    final PrintingInfo info = await Printing.info();
    if (!info.canShare) return LinkActionOutcome.unsupported;
    final bool completed = await Printing.sharePdf(
      bytes: await loadPdfBytes(cv),
      filename: '${_safeName(cv.username)}-${cv.documentKind.storageValue}.pdf',
    );
    return completed
        ? LinkActionOutcome.completed
        : LinkActionOutcome.cancelled;
  }

  static bool _hasPdfSignature(Uint8List bytes) {
    return bytes.length >= 5 &&
        bytes[0] == 0x25 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x44 &&
        bytes[3] == 0x46 &&
        bytes[4] == 0x2d;
  }

  static String _safeName(String value) {
    final String safe = value
        .replaceAll(RegExp(r'[<>:"/\\|?*\u0000-\u001f]'), '-')
        .replaceAll(RegExp(r'\s+'), '-')
        .replaceAll(RegExp(r'-+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '')
        .toLowerCase();
    return safe.isEmpty ? 'cvhere-resume' : safe;
  }
}
