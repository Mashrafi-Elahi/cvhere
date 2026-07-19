import '../models/cv_view_analytics.dart';

class ViewEventPolicy {
  ViewEventPolicy._();

  static const List<String> _crawlerMarkers = <String>[
    'bingbot',
    'facebookexternalhit',
    'facebot',
    'googlebot',
    'healthcheck',
    'linkedinbot',
    'meta-externalagent',
    'pingdom',
    'slackbot',
    'statuscake',
    'twitterbot',
    'uptimerobot',
    'whatsapp',
    'yandexbot',
  ];

  static bool isKnownCrawler(String? userAgent) {
    final String normalized = userAgent?.trim().toLowerCase() ?? '';
    if (normalized.isEmpty) return false;
    return _crawlerMarkers.any(normalized.contains);
  }

  static bool shouldCount({
    required bool pdfLoaded,
    required bool isSignedInOwner,
    required String? userAgent,
  }) =>
      pdfLoaded && !isSignedInOwner && !isKnownCrawler(userAgent);

  static CvViewSource classifySource({
    String? sourceParameter,
    String? trackingCode,
    String? referrer,
  }) {
    if (trackingCode?.trim().isNotEmpty ?? false) {
      return CvViewSource.trackedApplicationLink;
    }

    switch (sourceParameter?.trim().toLowerCase()) {
      case 'linkedin':
        return CvViewSource.linkedin;
      case 'whatsapp':
        return CvViewSource.whatsapp;
      case 'email':
        return CvViewSource.email;
      case 'facebook':
        return CvViewSource.facebook;
      case 'messenger':
        return CvViewSource.messenger;
      case 'x':
      case 'twitter':
        return CvViewSource.xTwitter;
    }

    final String? host = _referrerHost(referrer);
    if (host == null) return CvViewSource.direct;
    if (host == 'cvhere.me' || host.endsWith('.cvhere.me')) {
      return CvViewSource.cvhere;
    }
    if (host.contains('linkedin.')) return CvViewSource.linkedin;
    if (host.contains('whatsapp.')) return CvViewSource.whatsapp;
    if (host.contains('facebook.')) return CvViewSource.facebook;
    if (host.contains('messenger.')) return CvViewSource.messenger;
    if (host == 'x.com' ||
        host.endsWith('.x.com') ||
        host.contains('twitter.')) {
      return CvViewSource.xTwitter;
    }
    return CvViewSource.otherReferral;
  }

  static String? _referrerHost(String? referrer) {
    final String value = referrer?.trim() ?? '';
    if (value.isEmpty) return null;
    return Uri.tryParse(value)?.host.toLowerCase();
  }
}
