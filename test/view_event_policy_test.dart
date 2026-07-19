import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:resume_me/src/models/cv_view_analytics.dart';
import 'package:resume_me/src/services/anonymous_view_deduplicator.dart';
import 'package:resume_me/src/services/view_event_policy.dart';

void main() {
  group('AnonymousViewDeduplicator', () {
    test('uses an opaque random identifier and suppresses refresh spam', () {
      final String visitorHash =
          AnonymousViewDeduplicator.createVisitorHash(random: Random(7));
      expect(
        AnonymousViewDeduplicator.isValidVisitorHash(visitorHash),
        isTrue,
      );

      final AnonymousViewDeduplicator deduplicator = AnonymousViewDeduplicator(
        cooldown: const Duration(minutes: 30),
      );
      final DateTime firstView = DateTime.utc(2026, 7, 19, 12);
      expect(
        deduplicator.shouldRecord(
          publishedCvId: 'cv-1',
          anonymousVisitorHash: visitorHash,
          viewedAt: firstView,
        ),
        isTrue,
      );
      expect(
        deduplicator.shouldRecord(
          publishedCvId: 'cv-1',
          anonymousVisitorHash: visitorHash,
          viewedAt: firstView.add(const Duration(seconds: 5)),
        ),
        isFalse,
      );
      expect(
        deduplicator.shouldRecord(
          publishedCvId: 'cv-1',
          anonymousVisitorHash: visitorHash,
          viewedAt: firstView.add(const Duration(minutes: 31)),
        ),
        isTrue,
      );
    });

    test('deduplicates each CV independently', () {
      final String visitorHash =
          AnonymousViewDeduplicator.createVisitorHash(random: Random(9));
      final AnonymousViewDeduplicator deduplicator =
          AnonymousViewDeduplicator();
      final DateTime now = DateTime.utc(2026, 7, 19);

      expect(
        deduplicator.shouldRecord(
          publishedCvId: 'cv-1',
          anonymousVisitorHash: visitorHash,
          viewedAt: now,
        ),
        isTrue,
      );
      expect(
        deduplicator.shouldRecord(
          publishedCvId: 'cv-2',
          anonymousVisitorHash: visitorHash,
          viewedAt: now,
        ),
        isTrue,
      );
    });
  });

  group('ViewEventPolicy', () {
    test('counts only a successful non-owner human view', () {
      expect(
        ViewEventPolicy.shouldCount(
          pdfLoaded: true,
          isSignedInOwner: false,
          userAgent: 'Mozilla/5.0 Chrome/126',
        ),
        isTrue,
      );
      expect(
        ViewEventPolicy.shouldCount(
          pdfLoaded: false,
          isSignedInOwner: false,
          userAgent: 'Mozilla/5.0',
        ),
        isFalse,
      );
      expect(
        ViewEventPolicy.shouldCount(
          pdfLoaded: true,
          isSignedInOwner: true,
          userAgent: 'Mozilla/5.0',
        ),
        isFalse,
      );
    });

    test('excludes social previews, search crawlers and health checks', () {
      for (final String crawler in <String>[
        'LinkedInBot/1.0',
        'WhatsApp/2.0',
        'facebookexternalhit/1.1',
        'Googlebot/2.1',
        'UptimeRobot/2.0',
      ]) {
        expect(
          ViewEventPolicy.shouldCount(
            pdfLoaded: true,
            isSignedInOwner: false,
            userAgent: crawler,
          ),
          isFalse,
          reason: crawler,
        );
      }
    });

    test('classifies explicit, tracked, referrer and unknown sources honestly',
        () {
      expect(
        ViewEventPolicy.classifySource(sourceParameter: 'linkedin'),
        CvViewSource.linkedin,
      );
      expect(
        ViewEventPolicy.classifySource(
          sourceParameter: 'linkedin',
          trackingCode: 'opaque-code',
        ),
        CvViewSource.trackedApplicationLink,
      );
      expect(
        ViewEventPolicy.classifySource(
          referrer: 'https://app.cvhere.me/profile',
        ),
        CvViewSource.cvhere,
      );
      expect(
        ViewEventPolicy.classifySource(
          referrer: 'https://news.example/article',
        ),
        CvViewSource.otherReferral,
      );
      expect(ViewEventPolicy.classifySource(), CvViewSource.direct);
    });
  });
}
