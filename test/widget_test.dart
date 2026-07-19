import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:resume_me/src/config/app_config.dart';
import 'package:resume_me/src/hosting/cvhere_controller.dart';
import 'package:resume_me/src/hosting/host_models.dart';
import 'package:resume_me/src/hosting/hosting_backend.dart';
import 'package:resume_me/src/hosting/local_hosting_backend.dart';
import 'package:resume_me/src/hosting/unconfigured_hosting_backend.dart';
import 'package:resume_me/src/resume_me_app.dart';
import 'package:resume_me/src/screens/auth_page.dart';
import 'package:resume_me/src/screens/blog_page.dart';
import 'package:resume_me/src/screens/host_page.dart';
import 'package:resume_me/src/screens/insights_demo_page.dart';
import 'package:resume_me/src/screens/landing_page.dart';
import 'package:resume_me/src/screens/not_found_page.dart';
import 'package:resume_me/src/screens/public_cv_page.dart';
import 'package:resume_me/src/screens/report_page.dart';
import 'package:resume_me/src/services/pdf_scanning/local_pdf_scanner.dart';
import 'package:resume_me/src/services/pdf_scanning/pdf_scan_models.dart';
import 'package:resume_me/src/widgets/blue_scan_overlay.dart';
import 'package:resume_me/src/widgets/pdf_document_surface.dart';

void main() {
  testWidgets('landing Host my CV CTA opens the configured host route', (
    WidgetTester tester,
  ) async {
    final _TestApp app = await _pumpUnconfiguredApp(tester);
    addTearDown(app.controller.dispose);

    expect(find.byType(LandingPage), findsOneWidget);
    final Finder heroHost = find.byKey(const Key('hero-host-my-cv'));
    await tester.ensureVisible(heroHost);
    await tester.pump();
    await tester.tap(heroHost);
    await _pumpNavigation(tester);

    expect(find.text('Online hosting is not configured'), findsOneWidget);
    expect(find.text('View guest demo'), findsOneWidget);
    expect(find.textContaining('5 MB'), findsNothing);
    expect(find.textContaining('10 pages'), findsNothing);
    final BuildContext hostContext =
        tester.element(find.text('Online hosting is not configured'));
    expect(GoRouterState.of(hostContext).uri.path, '/host');
  });

  testWidgets(
    'landing keeps limits private and presents insights and rewards',
    (WidgetTester tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 900);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final _TestApp app = await _pumpUnconfiguredApp(tester);
      addTearDown(app.controller.dispose);

      expect(find.textContaining('5 MB'), findsNothing);
      expect(find.textContaining('10 pages'), findsNothing);
      await tester.scrollUntilVisible(
        find.byKey(const Key('landing-insights-preview')),
        700,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Know when your CV\ngets viewed.'), findsOneWidget);
      expect(
        find.textContaining('never a guessed visitor identity'),
        findsOneWidget,
      );
      expect(find.text('CV View Insights'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('landing-referral-section')),
        700,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text('Invite friends. Unlock view insights.'),
        findsOneWidget,
      );
      expect(find.text('6 months free'), findsOneWidget);
      expect(find.text('1 year free'), findsOneWidget);
      expect(find.text('3 years free'), findsOneWidget);
      expect(
        find.textContaining('100-user launch goal'),
        findsOneWidget,
      );

      await tester.scrollUntilVisible(
        find.byKey(const Key('footer-blog')),
        700,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('CVHere blog'), findsOneWidget);
      expect(find.textContaining('Built by'), findsNothing);
      expect(find.textContaining('GitHub'), findsNothing);
      expect(find.text('Open source'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('desktop header keeps primary actions visible at 100% zoom', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1024, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final _TestApp app = await _pumpUnconfiguredApp(tester);
    addTearDown(app.controller.dispose);

    expect(find.byKey(const Key('header-menu')), findsNothing);
    expect(find.byKey(const Key('header-login')), findsOneWidget);
    expect(find.byKey(const Key('header-how-it-works')), findsOneWidget);
    expect(find.byKey(const Key('header-blog')), findsOneWidget);
    expect(find.byKey(const Key('header-view-demo')), findsOneWidget);
    expect(find.byKey(const Key('header-host')), findsOneWidget);
    expect(find.text('Open source'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact header menu preserves every action after browser zoom', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(768, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final _TestApp app = await _pumpUnconfiguredApp(tester);
    addTearDown(app.controller.dispose);

    expect(find.byKey(const Key('header-host')), findsOneWidget);
    expect(find.byKey(const Key('header-menu')), findsOneWidget);
    expect(find.byKey(const Key('header-login')), findsNothing);

    await tester.tap(find.byKey(const Key('header-menu')));
    await _pumpAnimation(tester);
    expect(
      find.byKey(const Key('header-menu-how-it-works')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('header-menu-blog')), findsOneWidget);
    expect(find.byKey(const Key('header-menu-view-demo')), findsOneWidget);
    expect(find.byKey(const Key('header-menu-account')), findsOneWidget);

    await tester.tap(find.byKey(const Key('header-menu-account')));
    await _pumpNavigation(tester);
    expect(find.byType(AuthPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('feedback advances automatically and keeps manual controls', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1024, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final _TestApp app = await _pumpUnconfiguredApp(tester);
    addTearDown(app.controller.dispose);

    await tester.scrollUntilVisible(
      find.byKey(const Key('feedback-position')),
      700,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('1 / 3'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 4800));
    await tester.pump(const Duration(milliseconds: 540));
    expect(find.text('2 / 3'), findsOneWidget);

    final Finder nextFeedback = find.byKey(const Key('feedback-next'));
    await tester.ensureVisible(nextFeedback);
    await tester.pump();
    await tester.tap(nextFeedback);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 540));
    expect(find.text('3 / 3'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 4800));
    await tester.pump(const Duration(milliseconds: 540));
    expect(find.text('1 / 3'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 4800));
    await tester.pump(const Duration(milliseconds: 540));
    expect(find.text('2 / 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop How it works control scrolls to the real section', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final _TestApp app = await _pumpUnconfiguredApp(tester);
    addTearDown(app.controller.dispose);
    await tester.tap(find.text('How it works'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    final Rect section =
        tester.getRect(find.text('From PDF to useful signal.'));
    expect(section.top, greaterThanOrEqualTo(0));
    expect(section.bottom, lessThanOrEqualTo(900));
    expect(tester.takeException(), isNull);
  });

  testWidgets('landing hero scan, promise and channel ticker visibly move', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final SemanticsHandle semantics = tester.ensureSemantics();

    final _TestApp app = await _pumpUnconfiguredApp(tester);
    addTearDown(app.controller.dispose);

    expect(find.byKey(const Key('hero-kinetic-promise')), findsOneWidget);
    expect(
      find.bySemanticsLabel('Know when it gets viewed.'),
      findsOneWidget,
    );
    final Alignment scanStart = tester
        .widget<Align>(find.byKey(const Key('landing-scan-line')))
        .alignment as Alignment;

    await tester.pump(const Duration(milliseconds: 900));

    final Alignment scanLater = tester
        .widget<Align>(find.byKey(const Key('landing-scan-line')))
        .alignment as Alignment;
    expect(scanLater.y, isNot(scanStart.y));

    await tester.drag(
      find.byType(CustomScrollView),
      const Offset(0, -700),
    );
    await tester.pump();
    expect(find.byKey(const Key('landing-channel-ticker')), findsOneWidget);
    final double tickerStart = tester
        .widget<Transform>(find.byKey(const Key('landing-channel-track')))
        .transform
        .storage[12];

    await tester.pump(const Duration(milliseconds: 900));

    final double tickerLater = tester
        .widget<Transform>(find.byKey(const Key('landing-channel-track')))
        .transform
        .storage[12];
    expect(tickerLater, lessThan(tickerStart));

    await tester.pump(const Duration(milliseconds: 2200));
    expect(
      find.bySemanticsLabel('Track each private application link.'),
      findsOneWidget,
    );
    semantics.dispose();
    expect(tester.takeException(), isNull);
  });

  testWidgets('header Blog opens the developer note and its CTAs work', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1024, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final _TestApp app = await _pumpUnconfiguredApp(tester);
    addTearDown(app.controller.dispose);

    await tester.tap(find.byKey(const Key('header-blog')));
    await _pumpNavigation(tester);

    expect(find.byType(BlogPage), findsOneWidget);
    expect(find.text('Did they even open my CV?'), findsOneWidget);
    expect(
      find.textContaining('did the public CV page load?'),
      findsOneWidget,
    );

    await tester.scrollUntilVisible(
      find.byKey(const Key('blog-demo-cta')),
      700,
      scrollable: find.byType(Scrollable).first,
    );
    final Finder blogDemo = find.byKey(const Key('blog-demo-cta'));
    await tester.ensureVisible(blogDemo);
    await tester.pump();
    await tester.tap(blogDemo);
    await _pumpNavigation(tester);
    expect(find.byType(PublicCvPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'missing configuration disables login while the signed-out demo resolves',
    (WidgetTester tester) async {
      final _TestApp app = await _pumpUnconfiguredApp(tester);
      addTearDown(app.controller.dispose);

      _go(tester, '/login');
      await _pumpNavigation(tester);
      expect(find.byType(AuthPage), findsOneWidget);
      expect(find.byKey(const Key('auth-not-configured')), findsOneWidget);
      final TextFormField emailField = tester.widget<TextFormField>(
        find.byKey(const Key('login-email')),
      );
      expect(emailField.enabled, isFalse);

      final demo = await app.controller.resolvePublicCv('demo');
      expect(demo.canDisplayPdf, isTrue);
      expect(
        demo.pdfBytes!.take(5),
        orderedEquals(<int>[0x25, 0x50, 0x44, 0x46, 0x2D]),
      );

      _go(tester, '/u/demo');
      await _pumpUntil(
        tester,
        find.byKey(const Key('public-download-pdf')),
      );
      expect(find.byType(PublicCvPage), findsOneWidget);
      expect(find.text('Ayesha Rahman'), findsOneWidget);
      expect(
        find.byKey(const Key('public-live-demo-badge')),
        findsOneWidget,
      );
      expect(
        find.textContaining('No account or backend is required'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('report-cv-flag')), findsOneWidget);
      expect(find.text('Report'), findsOneWidget);
      expect(find.byKey(const Key('public-download-pdf')), findsOneWidget);
      expect(find.byKey(const Key('public-share-link')), findsOneWidget);
      expect(
        find.byKey(const Key('public-demo-owner-insights')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('profile-publish')), findsNothing);
      expect(find.byKey(const Key('replace-pdf')), findsNothing);
      expect(
        find.descendant(
          of: find.byType(PublicCvPage),
          matching: find.byKey(const Key('header-login')),
        ),
        findsNothing,
      );

      await tester.tap(find.byKey(const Key('public-open-pdf')));
      await _pumpNavigation(tester);
      expect(find.text('Ayesha Rahman · CV'), findsOneWidget);
      expect(find.byType(PdfDocumentSurface), findsNWidgets(2));
      Navigator.of(
        tester.element(find.byType(PdfDocumentSurface).last),
      ).pop();
      await _pumpNavigation(tester);
    },
  );

  testWidgets('resume route is distinct from the permanent CV route', (
    WidgetTester tester,
  ) async {
    final _TestApp app = await _pumpApp(
      tester,
      backend: LocalHostingBackend(persist: false),
    );
    addTearDown(app.controller.dispose);

    _go(tester, '/r/not-published');
    await _pumpUntil(
      tester,
      find.byKey(const Key('public-cv-missing')),
    );
    expect(find.text('Résumé not found'), findsOneWidget);
    expect(find.textContaining('résumé'), findsWidgets);
  });

  testWidgets('signup enforces known email providers and opens host flow', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 1000);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final _TestApp app = await _pumpApp(
      tester,
      backend: LocalHostingBackend(persist: false),
    );
    addTearDown(app.controller.dispose);
    _go(tester, '/signup');
    await _pumpNavigation(tester);

    expect(
      find.text('One month included when you create an account.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('auth-google')), findsOneWidget);
    expect(find.byKey(const Key('auth-linkedin')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('signup-display-name')),
      'Known Provider Owner',
    );
    await tester.enterText(
      find.byKey(const Key('signup-email')),
      'owner@unknown-provider.example',
    );
    await tester.enterText(
      find.byKey(const Key('signup-password')),
      'strong-password',
    );
    await tester.ensureVisible(find.byKey(const Key('submit-signup')));
    await tester.tap(find.byKey(const Key('submit-signup')));
    await tester.pump();
    expect(find.textContaining('supported email provider'), findsOneWidget);
    expect(app.controller.isAuthenticated, isFalse);
    await tester.pump(const Duration(milliseconds: 250));

    await tester.enterText(
      find.byKey(const Key('signup-email')),
      'owner@proton.me',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    tester.testTextInput.hide();
    await tester.pump();
    final Finder submit = find.byKey(const Key('submit-signup'));
    await tester.ensureVisible(submit);
    await tester.pump();
    expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
    await tester.tap(submit);
    await _pumpUntil(tester, find.byType(HostPage));

    expect(app.controller.isAuthenticated, isTrue);
    expect(find.byType(HostPage), findsOneWidget);
    _go(tester, '/host?type=resume');
    await _pumpNavigation(tester);
    expect(
      find.textContaining('cvhere.me/r/username'),
      findsOneWidget,
    );
  });

  testWidgets('guest demo switches between recruiter and owner insights views',
      (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1024, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final _TestApp app = await _pumpUnconfiguredApp(tester);
    addTearDown(app.controller.dispose);
    _go(tester, '/u/demo');
    await _pumpUntil(
      tester,
      find.byKey(const Key('public-demo-owner-insights')),
    );

    await tester.tap(find.byKey(const Key('public-demo-owner-insights')));
    await _pumpNavigation(tester);
    expect(find.byType(InsightsDemoPage), findsOneWidget);
    expect(find.text('OWNER VIEW · FICTIONAL DATA'), findsOneWidget);
    expect(find.text('Last 7 days'), findsOneWidget);
    expect(
      find.byKey(const Key('insights-demo-tracked-link')),
      findsOneWidget,
    );

    await tester.tap(find.text('30d'));
    await tester.pump();
    expect(find.text('Last 30 days'), findsOneWidget);

    await tester.tap(
      find.byKey(const Key('insights-demo-recruiter-view')),
    );
    await _pumpNavigation(tester);
    expect(find.byType(PublicCvPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('referral survives switching between signup and login', (
    WidgetTester tester,
  ) async {
    final _TestApp app = await _pumpUnconfiguredApp(tester);
    addTearDown(app.controller.dispose);

    _go(tester, '/signup?ref=founding-friend');
    await _pumpNavigation(tester);
    expect(find.textContaining('founding-friend invited you'), findsWidgets);

    final Finder switchToLogin = find.byKey(const Key('switch-to-login'));
    await tester.ensureVisible(switchToLogin);
    await tester.pump();
    await tester.tap(switchToLogin);
    await _pumpNavigation(tester);
    expect(find.textContaining('founding-friend invited you'), findsWidgets);
    final BuildContext loginContext =
        tester.element(find.byKey(const Key('switch-to-signup')));
    expect(
      GoRouterState.of(loginContext).uri.queryParameters['ref'],
      'founding-friend',
    );
  });

  testWidgets('unknown route renders a useful 404 and can return home', (
    WidgetTester tester,
  ) async {
    final _TestApp app = await _pumpUnconfiguredApp(tester);
    addTearDown(app.controller.dispose);

    _go(tester, '/definitely-not-a-cvhere-route');
    await _pumpNavigation(tester);
    expect(find.byType(NotFoundPage), findsOneWidget);
    expect(find.text('That page does not live here.'), findsOneWidget);
    expect(find.text('/definitely-not-a-cvhere-route'), findsOneWidget);

    await tester.tap(find.text('Go home'));
    await _pumpNavigation(tester);
    expect(find.byType(LandingPage), findsOneWidget);
  });

  testWidgets('public routes distinguish missing and unpublished CVs', (
    WidgetTester tester,
  ) async {
    final LocalHostingBackend backend = LocalHostingBackend(persist: false);
    final _TestApp app = await _pumpApp(tester, backend: backend);
    addTearDown(app.controller.dispose);

    _go(tester, '/u/no-such-person');
    await _pumpUntil(tester, find.byKey(const Key('public-cv-missing')));
    expect(find.text('CV not found'), findsOneWidget);

    expect(
      await tester.runAsync<bool>(() => app.controller.signUp(
            email: 'private-owner@gmail.com',
            password: 'strong-password',
            displayName: 'Private Owner',
          )),
      isTrue,
    );
    expect(
      await tester.runAsync<bool>(() => app.controller.claimUsername(
            username: 'private-owner',
            displayName: 'Private Owner',
          )),
      isTrue,
    );
    _go(tester, '/u/private-owner');
    await _pumpUntil(
      tester,
      find.byKey(const Key('public-cv-unpublished')),
    );
    expect(find.text('This CV is private'), findsOneWidget);
    expect(find.byKey(const Key('report-cv-flag')), findsNothing);
  });

  testWidgets('owner referral panel shows verified progress and records invite',
      (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1024, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final _ReferralBackend backend = _ReferralBackend(referralCount: 3);
    final _TestApp app = await _pumpApp(tester, backend: backend);
    addTearDown(app.controller.dispose);

    expect(
      await tester.runAsync<bool>(() => app.controller.signUp(
            email: 'community-builder@gmail.com',
            password: 'strong-password',
            displayName: 'Community Builder',
          )),
      isTrue,
    );
    expect(
      await tester.runAsync<bool>(() => app.controller.claimUsername(
            username: 'community-builder',
            displayName: 'Community Builder',
          )),
      isTrue,
    );

    _go(tester, '/profile?ref=founding-friend');
    await _pumpNavigation(tester);
    await _pumpUntil(tester, find.byKey(const Key('owner-public-link')));
    final Finder profileScrollable = find.ancestor(
      of: find.byKey(const Key('owner-public-link')),
      matching: find.byType(Scrollable),
    );
    expect(profileScrollable, findsOneWidget);
    final ScrollableState profileScroll =
        tester.state<ScrollableState>(profileScrollable);
    for (var attempt = 0;
        attempt < 30 &&
            find.byKey(const Key('profile-referral-panel')).evaluate().isEmpty;
        attempt++) {
      final double offset = profileScroll.position.pixels + 500;
      profileScroll.position.jumpTo(
        offset.clamp(0, profileScroll.position.maxScrollExtent).toDouble(),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const Key('profile-referral-panel')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('profile-referral-panel')));
    await tester.pump();
    await _pumpUntil(tester, find.byKey(const Key('referral-progress')));

    expect(backend.registeredReferrer, 'founding-friend');
    expect(
      tester.widget<Text>(find.byKey(const Key('referral-count'))).data,
      '3',
    );
    expect(
      tester
          .widget<Semantics>(find.byKey(const Key('referral-progress')))
          .properties
          .label,
      contains('2 to 6 months free'),
    );
    expect(find.byKey(const Key('share-referral-link')), findsOneWidget);
    expect(find.byKey(const Key('copy-referral-link')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('signed-in owner validates availability before claiming username',
      (
    WidgetTester tester,
  ) async {
    final LocalHostingBackend backend = LocalHostingBackend(persist: false);
    final CvHereController controller = CvHereController(
      backend: backend,
      pdfScanner: const LocalPdfScanner(parser: _WidgetTestParser()),
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    expect(
      await tester.runAsync<bool>(() => controller.signUp(
            email: 'claim-owner@gmail.com',
            password: 'strong-password',
            displayName: 'Claim Owner',
          )),
      isTrue,
    );
    await tester.pumpWidget(
      CvHereApp(config: _demoConfig, controller: controller),
    );
    await tester.pump();

    _go(tester, '/host');
    await _pumpNavigation(tester);
    expect(find.byType(HostPage), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('claim-display-name')),
      'Claim Owner',
    );
    await tester.enterText(
      find.byKey(const Key('claim-username')),
      'claim-owner',
    );
    await tester.pump(const Duration(milliseconds: 550));
    await tester.pump(const Duration(milliseconds: 100));

    final FilledButton claimButton = tester.widget<FilledButton>(
      find.byKey(const Key('claim-username-submit')),
    );
    expect(claimButton.onPressed, isNotNull);
    await tester.ensureVisible(
      find.byKey(const Key('claim-username-submit')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('claim-username-submit')));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump();

    expect(controller.ownerCv?.username, 'claim-owner');
    expect(find.byKey(const Key('select-pdf')), findsOneWidget);
    expect(
      find.byKey(const Key('authenticated-upload-limits')),
      findsOneWidget,
    );
    expect(find.textContaining('10 MB maximum'), findsOneWidget);
    expect(find.textContaining('10 pages'), findsOneWidget);

    await tester.tap(find.text('Résumé · 5 MB · 30 days'));
    await tester.pump();
    expect(controller.selectedDocumentKind, HostedDocumentKind.resume);
    expect(find.textContaining('5 MB maximum'), findsOneWidget);
  });

  testWidgets(
      'report route submits a selected reason without exposing owner UI', (
    WidgetTester tester,
  ) async {
    final _ReportSpyBackend backend = _ReportSpyBackend();
    final _TestApp app = await _pumpApp(tester, backend: backend);
    addTearDown(app.controller.dispose);

    _go(tester, '/report/demo');
    await _pumpNavigation(tester);
    expect(find.byType(ReportPage), findsOneWidget);
    expect(find.text('Report /u/demo'), findsOneWidget);

    await tester.tap(find.byKey(const Key('report-reason')));
    await _pumpAnimation(tester);
    await tester.tap(find.text('Malware or suspicious file').last);
    await _pumpAnimation(tester);
    await tester.enterText(
      find.byKey(const Key('report-details')),
      'The recruiter viewer showed unexpected content.',
    );
    await tester.tap(find.byKey(const Key('submit-report')));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump();

    expect(find.text('Report received'), findsOneWidget);
    expect(find.text('Return to CV'), findsOneWidget);
    expect(backend.reason, 'malware_or_suspicious');
    expect(backend.documentKind, HostedDocumentKind.cv);
    expect(
      backend.details,
      'The recruiter viewer showed unexpected content.',
    );
  });

  testWidgets('blue scanner exposes real progress and cancellation', (
    WidgetTester tester,
  ) async {
    var cancelled = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 500,
            height: 700,
            child: BlueScanOverlay(
              progress: const PdfScanProgress(
                PdfScanStage.extractingResumeText,
              ),
              onCancel: () => cancelled = true,
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('blue-scanner')), findsOneWidget);
    expect(find.text('Extracting resume text'), findsOneWidget);
    expect(find.text('56%'), findsOneWidget);
    await tester.tap(find.byKey(const Key('cancel-pdf-scan')));
    await tester.pump();
    expect(cancelled, isTrue);
  });

  for (final double width in <double>[360, 768, 1024, 1440]) {
    testWidgets('landing remains actionable at ${width.toInt()} CSS pixels', (
      WidgetTester tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 900);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final _TestApp app = await _pumpUnconfiguredApp(tester);
      addTearDown(app.controller.dispose);
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        find.byKey(const Key('landing-start-free')),
        700,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
      final Rect ctaBounds =
          tester.getRect(find.byKey(const Key('landing-start-free')));
      expect(ctaBounds.width, greaterThan(80));
      expect(ctaBounds.left, greaterThanOrEqualTo(0));
      expect(ctaBounds.right, lessThanOrEqualTo(width));

      await tester.ensureVisible(
        find.byKey(const Key('landing-start-free')),
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('landing-start-free')));
      await _pumpNavigation(tester);
      expect(find.byType(AuthPage), findsOneWidget);
      expect(find.byKey(const Key('auth-not-configured')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'host, profile, demo and report routes fit ${width.toInt()} CSS pixels',
      (WidgetTester tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 900);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);

        final LocalHostingBackend backend = LocalHostingBackend(persist: false);
        final _TestApp app = await _pumpApp(tester, backend: backend);
        addTearDown(app.controller.dispose);
        expect(
          await tester.runAsync<bool>(() => app.controller.signUp(
                email: 'responsive-owner@gmail.com',
                password: 'strong-password',
                displayName: 'Responsive Owner',
              )),
          isTrue,
        );
        expect(
          await tester.runAsync<bool>(() => app.controller.claimUsername(
                username: 'responsive-owner',
                displayName: 'Responsive Owner',
              )),
          isTrue,
        );

        for (final String route in <String>[
          '/host',
          '/blog',
          '/profile',
          '/u/demo',
          '/demo/insights',
          '/report/demo',
        ]) {
          _go(tester, route);
          await _pumpNavigation(tester);
          final Object? routeException = tester.takeException();
          expect(
            routeException,
            isNull,
            reason: '$route overflowed at ${width.toInt()}px',
          );
        }

        expect(find.byType(ReportPage), findsOneWidget);
        expect(find.byKey(const Key('submit-report')), findsOneWidget);
      },
    );
  }
}

const AppConfig _unconfiguredConfig = AppConfig(
  supabaseUrl: '',
  supabasePublishableKey: '',
  demoMode: false,
  siteOrigin: 'https://cvhere.me',
  scannerApiUrl: '',
  pythonScannerEnabled: false,
);

const AppConfig _demoConfig = AppConfig(
  supabaseUrl: '',
  supabasePublishableKey: '',
  demoMode: true,
  siteOrigin: 'https://cvhere.me',
  scannerApiUrl: '',
  pythonScannerEnabled: false,
);

Future<_TestApp> _pumpUnconfiguredApp(WidgetTester tester) {
  return _pumpApp(
    tester,
    backend: const UnconfiguredHostingBackend(),
    config: _unconfiguredConfig,
  );
}

Future<_TestApp> _pumpApp(
  WidgetTester tester, {
  required HostingBackend backend,
  AppConfig config = _demoConfig,
}) async {
  final CvHereController controller = CvHereController(
    backend: backend,
    pdfScanner: const LocalPdfScanner(parser: _WidgetTestParser()),
  );
  await controller.initialize();
  await tester.pumpWidget(
    CvHereApp(config: config, controller: controller),
  );
  await tester.pump();
  return _TestApp(controller);
}

void _go(WidgetTester tester, String location) {
  final BuildContext context = tester.element(find.byType(Scaffold).first);
  GoRouter.of(context).go(location);
}

Future<void> _pumpNavigation(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _pumpAnimation(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

Future<void> _pumpUntil(
  WidgetTester tester,
  Finder finder, {
  int maxFrames = 30,
}) async {
  for (var frame = 0; frame < maxFrames; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
    if (finder.evaluate().isNotEmpty) return;
  }
  expect(finder, findsWidgets);
}

class _TestApp {
  const _TestApp(this.controller);

  final CvHereController controller;
}

class _WidgetTestParser implements PdfDocumentParser {
  const _WidgetTestParser();

  @override
  Future<PdfParserSession> open(
    Uint8List bytes, {
    required String sourceName,
    PdfScanCancellationToken? cancellationToken,
  }) {
    throw UnimplementedError('Widget route tests do not scan PDFs.');
  }
}

class _ReportSpyBackend extends LocalHostingBackend {
  _ReportSpyBackend() : super(persist: false);

  String? reason;
  String? details;
  HostedDocumentKind? documentKind;

  @override
  Future<void> submitReport({
    required String username,
    required HostedDocumentKind documentKind,
    required String reason,
    String? details,
  }) async {
    this.reason = reason;
    this.details = details;
    this.documentKind = documentKind;
  }
}

class _ReferralBackend extends LocalHostingBackend {
  _ReferralBackend({required this.referralCount}) : super(persist: false);

  final int referralCount;
  String? registeredReferrer;

  @override
  Future<void> registerReferral(String referrer) async {
    registeredReferrer = referrer;
  }

  @override
  Future<int> loadReferralCount() async => referralCount;
}
