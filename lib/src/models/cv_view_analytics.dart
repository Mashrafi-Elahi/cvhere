import 'dart:convert';
import 'dart:math';

enum CvViewSource {
  linkedin('linkedin', 'LinkedIn'),
  whatsapp('whatsapp', 'WhatsApp'),
  email('email', 'Email'),
  facebook('facebook', 'Facebook'),
  messenger('messenger', 'Messenger'),
  xTwitter('x_twitter', 'X/Twitter'),
  direct('direct', 'Direct / Unknown'),
  cvhere('cvhere', 'CVHere'),
  trackedApplicationLink(
    'tracked_application_link',
    'Tracked application link',
  ),
  otherReferral('other_referral', 'Other referral');

  const CvViewSource(this.value, this.label);

  final String value;
  final String label;

  static CvViewSource fromValue(String value) {
    for (final CvViewSource source in CvViewSource.values) {
      if (source.value == value) return source;
    }
    throw FormatException('Unsupported view source: $value');
  }
}

enum CvDeviceCategory {
  mobile,
  tablet,
  desktop;

  static CvDeviceCategory fromValue(String value) {
    for (final CvDeviceCategory category in CvDeviceCategory.values) {
      if (category.name == value) return category;
    }
    throw FormatException('Unsupported device category: $value');
  }

  static CvDeviceCategory fromViewportWidth(double width) {
    if (width < 600) return CvDeviceCategory.mobile;
    if (width < 1024) return CvDeviceCategory.tablet;
    return CvDeviceCategory.desktop;
  }
}

enum CvAnalyticsRange {
  sevenDays(7),
  thirtyDays(30),
  ninetyDays(90);

  const CvAnalyticsRange(this.days);

  final int days;

  static CvAnalyticsRange fromDays(int days) {
    for (final CvAnalyticsRange range in CvAnalyticsRange.values) {
      if (range.days == days) return range;
    }
    throw FormatException('Unsupported analytics range: $days days');
  }
}

class CvViewEvent {
  CvViewEvent({
    required this.id,
    required this.publishedCvId,
    required this.ownerId,
    required this.viewedAt,
    required this.source,
    required this.deviceCategory,
    required this.anonymousVisitorHash,
    required this.isBot,
    this.countryCode,
    this.trackingLinkId,
  }) {
    if (id.isEmpty || publishedCvId.isEmpty || ownerId.isEmpty) {
      throw const FormatException(
        'View ID, published CV ID and owner ID are required.',
      );
    }
    if (anonymousVisitorHash.isEmpty) {
      throw const FormatException('Anonymous visitor hash is required.');
    }
  }

  factory CvViewEvent.fromJson(Map<String, dynamic> json) {
    final Object? isBot = json['is_bot'];
    if (isBot is! bool) {
      throw const FormatException('is_bot must be a boolean.');
    }
    return CvViewEvent(
      id: _requiredString(json, 'id'),
      publishedCvId: _requiredString(json, 'published_cv_id'),
      ownerId: _requiredString(json, 'owner_id'),
      viewedAt: _requiredDateTime(json, 'viewed_at'),
      countryCode: _optionalCountryCode(json['country_code']),
      source: CvViewSource.fromValue(_requiredString(json, 'source')),
      deviceCategory: CvDeviceCategory.fromValue(
        _requiredString(json, 'device_category'),
      ),
      anonymousVisitorHash: _requiredString(
        json,
        'anonymous_visitor_hash',
      ),
      trackingLinkId: _optionalString(json, 'tracking_link_id'),
      isBot: isBot,
    );
  }

  final String id;
  final String publishedCvId;
  final String ownerId;
  final DateTime viewedAt;
  final String? countryCode;
  final CvViewSource source;
  final CvDeviceCategory deviceCategory;
  final String anonymousVisitorHash;
  final String? trackingLinkId;
  final bool isBot;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'published_cv_id': publishedCvId,
        'owner_id': ownerId,
        'viewed_at': viewedAt.toUtc().toIso8601String(),
        'country_code': countryCode,
        'source': source.value,
        'device_category': deviceCategory.name,
        'anonymous_visitor_hash': anonymousVisitorHash,
        'tracking_link_id': trackingLinkId,
        'is_bot': isBot,
      };
}

class TrackingLinkState {
  TrackingLinkState({
    required this.id,
    required this.ownerId,
    required this.publishedCvId,
    required this.privateLabel,
    required this.code,
    required this.isEnabled,
    required this.createdAt,
    this.company,
    this.jobTitle,
    this.viewCount = 0,
    this.uniqueVisitorCount = 0,
    this.lastViewedAt,
  }) {
    if (id.isEmpty || ownerId.isEmpty || publishedCvId.isEmpty) {
      throw const FormatException(
        'Tracking link ID, owner ID and published CV ID are required.',
      );
    }
    if (privateLabel.trim().isEmpty) {
      throw const FormatException('A private tracking-link label is required.');
    }
    if (!isValidCode(code)) {
      throw const FormatException('Tracking-link code is invalid.');
    }
    if (viewCount < 0 || uniqueVisitorCount < 0) {
      throw const FormatException('Tracking-link counts cannot be negative.');
    }
  }

  factory TrackingLinkState.fromJson(Map<String, dynamic> json) {
    final Object? isEnabled = json['is_enabled'];
    if (isEnabled is! bool) {
      throw const FormatException('is_enabled must be a boolean.');
    }
    return TrackingLinkState(
      id: _requiredString(json, 'id'),
      ownerId: _requiredString(json, 'owner_id'),
      publishedCvId: _requiredString(json, 'published_cv_id'),
      privateLabel: _requiredString(json, 'private_label'),
      company: _optionalString(json, 'company'),
      jobTitle: _optionalString(json, 'job_title'),
      code: _requiredString(json, 'code'),
      isEnabled: isEnabled,
      createdAt: _requiredDateTime(json, 'created_at'),
      viewCount: _optionalInt(json, 'view_count') ?? 0,
      uniqueVisitorCount: _optionalInt(json, 'unique_visitor_count') ?? 0,
      lastViewedAt: _optionalDateTime(json, 'last_viewed_at'),
    );
  }

  final String id;
  final String ownerId;
  final String publishedCvId;
  final String privateLabel;
  final String? company;
  final String? jobTitle;
  final String code;
  final bool isEnabled;
  final DateTime createdAt;
  final int viewCount;
  final int uniqueVisitorCount;
  final DateTime? lastViewedAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'owner_id': ownerId,
        'published_cv_id': publishedCvId,
        'private_label': privateLabel,
        'company': company,
        'job_title': jobTitle,
        'code': code,
        'is_enabled': isEnabled,
        'created_at': createdAt.toUtc().toIso8601String(),
        'view_count': viewCount,
        'unique_visitor_count': uniqueVisitorCount,
        'last_viewed_at': lastViewedAt?.toUtc().toIso8601String(),
      };

  /// Only the opaque code belongs in a visitor-facing URL.
  Map<String, String> get publicQueryParameters => <String, String>{'t': code};

  static bool isValidCode(String value) =>
      RegExp(r'^[A-Za-z0-9_-]{12,64}$').hasMatch(value);

  static String generateCode({Random? random, int byteLength = 12}) {
    if (byteLength < 9) {
      throw ArgumentError.value(
        byteLength,
        'byteLength',
        'Use at least 9 random bytes.',
      );
    }
    final Random generator = random ?? Random.secure();
    final List<int> bytes = List<int>.generate(
      byteLength,
      (int _) => generator.nextInt(256),
      growable: false,
    );
    return base64UrlEncode(bytes).replaceAll('=', '');
  }
}

class CvAnalyticsSummary {
  CvAnalyticsSummary({
    required this.range,
    required this.totalViews,
    required this.uniqueVisitors,
    required this.viewsToday,
    required this.viewsLastSevenDays,
    required Map<String, int> topCountries,
    required Map<CvViewSource, int> topSources,
    required List<CvViewEvent> recentActivity,
    this.lastViewedAt,
  })  : topCountries = Map<String, int>.unmodifiable(topCountries),
        topSources = Map<CvViewSource, int>.unmodifiable(topSources),
        recentActivity = List<CvViewEvent>.unmodifiable(recentActivity) {
    if (<int>[
      totalViews,
      uniqueVisitors,
      viewsToday,
      viewsLastSevenDays,
    ].any((int count) => count < 0)) {
      throw const FormatException('Analytics counts cannot be negative.');
    }
  }

  factory CvAnalyticsSummary.fromJson(Map<String, dynamic> json) {
    final Map<String, int> sourceCounts = _countMap(
      json['top_sources'],
      'top_sources',
    );
    return CvAnalyticsSummary(
      range: CvAnalyticsRange.fromDays(_requiredInt(json, 'range_days')),
      totalViews: _requiredInt(json, 'total_views'),
      uniqueVisitors: _requiredInt(json, 'unique_visitors'),
      viewsToday: _requiredInt(json, 'views_today'),
      viewsLastSevenDays: _requiredInt(json, 'views_last_7_days'),
      lastViewedAt: _optionalDateTime(json, 'last_viewed_at'),
      topCountries: _countMap(json['top_countries'], 'top_countries'),
      topSources: <CvViewSource, int>{
        for (final MapEntry<String, int> entry in sourceCounts.entries)
          CvViewSource.fromValue(entry.key): entry.value,
      },
      recentActivity: _viewEventList(json['recent_activity']),
    );
  }

  final CvAnalyticsRange range;
  final int totalViews;
  final int uniqueVisitors;
  final int viewsToday;
  final int viewsLastSevenDays;
  final DateTime? lastViewedAt;
  final Map<String, int> topCountries;
  final Map<CvViewSource, int> topSources;
  final List<CvViewEvent> recentActivity;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'range_days': range.days,
        'total_views': totalViews,
        'unique_visitors': uniqueVisitors,
        'views_today': viewsToday,
        'views_last_7_days': viewsLastSevenDays,
        'last_viewed_at': lastViewedAt?.toUtc().toIso8601String(),
        'top_countries': Map<String, int>.of(topCountries),
        'top_sources': <String, int>{
          for (final MapEntry<CvViewSource, int> entry in topSources.entries)
            entry.key.value: entry.value,
        },
        'recent_activity': recentActivity
            .map((CvViewEvent event) => event.toJson())
            .toList(growable: false),
      };
}

String _requiredString(Map<String, dynamic> json, String key) {
  final Object? value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('$key must be a non-empty string.');
  }
  return value;
}

String? _optionalString(Map<String, dynamic> json, String key) {
  final Object? value = json[key];
  if (value == null) return null;
  if (value is! String) throw FormatException('$key must be text.');
  final String cleaned = value.trim();
  return cleaned.isEmpty ? null : cleaned;
}

String? _optionalCountryCode(Object? value) {
  if (value == null) return null;
  if (value is! String || !RegExp(r'^[A-Za-z]{2}$').hasMatch(value)) {
    throw const FormatException('country_code must be a two-letter code.');
  }
  return value.toUpperCase();
}

int _requiredInt(Map<String, dynamic> json, String key) {
  final Object? value = json[key];
  if (value is! int) throw FormatException('$key must be an integer.');
  return value;
}

int? _optionalInt(Map<String, dynamic> json, String key) {
  final Object? value = json[key];
  if (value == null) return null;
  if (value is! int) throw FormatException('$key must be an integer.');
  return value;
}

DateTime _requiredDateTime(Map<String, dynamic> json, String key) {
  final Object? value = json[key];
  if (value is! String) throw FormatException('$key must be a timestamp.');
  final DateTime? parsed = DateTime.tryParse(value);
  if (parsed == null) throw FormatException('$key is not a valid timestamp.');
  return parsed;
}

DateTime? _optionalDateTime(Map<String, dynamic> json, String key) {
  final Object? value = json[key];
  if (value == null) return null;
  if (value is! String) throw FormatException('$key must be a timestamp.');
  final DateTime? parsed = DateTime.tryParse(value);
  if (parsed == null) throw FormatException('$key is not a valid timestamp.');
  return parsed;
}

Map<String, int> _countMap(Object? value, String key) {
  if (value is! Map<Object?, Object?>) {
    throw FormatException('$key must be a count map.');
  }
  final Map<String, int> result = <String, int>{};
  for (final MapEntry<Object?, Object?> entry in value.entries) {
    if (entry.key is! String ||
        entry.value is! int ||
        (entry.value! as int) < 0) {
      throw FormatException('$key contains an invalid count.');
    }
    result[entry.key! as String] = entry.value! as int;
  }
  return result;
}

List<CvViewEvent> _viewEventList(Object? value) {
  if (value is! List<Object?>) {
    throw const FormatException('recent_activity must be a list.');
  }
  return value.map((Object? item) {
    if (item is! Map<Object?, Object?>) {
      throw const FormatException(
        'recent_activity contains an invalid event.',
      );
    }
    final Map<String, dynamic> json = <String, dynamic>{};
    for (final MapEntry<Object?, Object?> entry in item.entries) {
      if (entry.key is! String) {
        throw const FormatException('Event JSON keys must be strings.');
      }
      json[entry.key! as String] = entry.value;
    }
    return CvViewEvent.fromJson(json);
  }).toList(growable: false);
}
