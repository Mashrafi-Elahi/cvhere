import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:resume_me/src/models/cv_view_analytics.dart';

void main() {
  test('view event JSON preserves privacy-safe analytics dimensions', () {
    final CvViewEvent event = CvViewEvent(
      id: 'view-1',
      publishedCvId: 'cv-1',
      ownerId: 'owner-1',
      viewedAt: DateTime.utc(2026, 7, 19, 12),
      countryCode: 'bd',
      source: CvViewSource.linkedin,
      deviceCategory: CvDeviceCategory.mobile,
      anonymousVisitorHash: 'abcdefghijklmnopqrstuv',
      trackingLinkId: 'link-1',
      isBot: false,
    );

    final CvViewEvent decoded = CvViewEvent.fromJson(
      _deepCopy(event.toJson()),
    );

    expect(decoded.countryCode, 'BD');
    expect(decoded.source, CvViewSource.linkedin);
    expect(decoded.deviceCategory, CvDeviceCategory.mobile);
    expect(decoded.isBot, isFalse);
    expect(decoded.toJson(), isNot(contains('ip')));
  });

  test('analytics ranges and device breakpoints are explicit', () {
    expect(CvAnalyticsRange.fromDays(7), CvAnalyticsRange.sevenDays);
    expect(CvAnalyticsRange.fromDays(30), CvAnalyticsRange.thirtyDays);
    expect(CvAnalyticsRange.fromDays(90), CvAnalyticsRange.ninetyDays);
    expect(
      () => CvAnalyticsRange.fromDays(365),
      throwsFormatException,
    );

    expect(
      CvDeviceCategory.fromViewportWidth(360),
      CvDeviceCategory.mobile,
    );
    expect(
      CvDeviceCategory.fromViewportWidth(768),
      CvDeviceCategory.tablet,
    );
    expect(
      CvDeviceCategory.fromViewportWidth(1440),
      CvDeviceCategory.desktop,
    );
  });

  test('tracking links keep private labels out of public parameters', () {
    final String code = TrackingLinkState.generateCode(random: Random(7));
    final TrackingLinkState link = TrackingLinkState(
      id: 'link-1',
      ownerId: 'owner-1',
      publishedCvId: 'cv-1',
      privateLabel: 'Acme — Software Engineer',
      company: 'Acme',
      jobTitle: 'Software Engineer',
      code: code,
      isEnabled: true,
      createdAt: DateTime.utc(2026, 7, 19),
      viewCount: 3,
      uniqueVisitorCount: 2,
    );

    expect(TrackingLinkState.isValidCode(code), isTrue);
    expect(link.publicQueryParameters, <String, String>{'t': code});
    expect(
      link.publicQueryParameters.values,
      isNot(contains(link.privateLabel)),
    );

    final TrackingLinkState decoded = TrackingLinkState.fromJson(
      _deepCopy(link.toJson()),
    );
    expect(decoded.privateLabel, 'Acme — Software Engineer');
    expect(decoded.viewCount, 3);
  });

  test('analytics summary JSON is immutable and round-trips counts', () {
    final Map<String, int> countries = <String, int>{'BD': 3};
    final Map<CvViewSource, int> sources = <CvViewSource, int>{
      CvViewSource.linkedin: 2,
      CvViewSource.direct: 1,
    };
    final CvAnalyticsSummary summary = CvAnalyticsSummary(
      range: CvAnalyticsRange.thirtyDays,
      totalViews: 3,
      uniqueVisitors: 2,
      viewsToday: 1,
      viewsLastSevenDays: 2,
      lastViewedAt: DateTime.utc(2026, 7, 19),
      topCountries: countries,
      topSources: sources,
      recentActivity: const <CvViewEvent>[],
    );
    countries['US'] = 10;
    sources[CvViewSource.email] = 10;

    expect(summary.topCountries, <String, int>{'BD': 3});
    expect(summary.topSources, <CvViewSource, int>{
      CvViewSource.linkedin: 2,
      CvViewSource.direct: 1,
    });

    final CvAnalyticsSummary decoded = CvAnalyticsSummary.fromJson(
      _deepCopy(summary.toJson()),
    );
    expect(decoded.range, CvAnalyticsRange.thirtyDays);
    expect(decoded.uniqueVisitors, 2);
    expect(decoded.topCountries, <String, int>{'BD': 3});
  });
}

Map<String, dynamic> _deepCopy(Map<String, dynamic> json) =>
    jsonDecode(jsonEncode(json)) as Map<String, dynamic>;
