import 'package:web/web.dart' as web;

String? currentBrowserReferrer() {
  final String value = web.document.referrer.trim();
  return value.isEmpty ? null : value;
}
