import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resume_me/src/config/app_config.dart';
import 'package:resume_me/src/hosting/cvhere_controller.dart';
import 'package:resume_me/src/hosting/unconfigured_hosting_backend.dart';
import 'package:resume_me/src/resume_me_app.dart';
import 'package:resume_me/src/services/pdf_scanning/local_pdf_scanner.dart';
import 'package:resume_me/src/services/pdf_scanning/pdf_scan_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final FontLoader interfaceFont = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/NotoSans-Regular.ttf'));
    final FontLoader displayFont = FontLoader('Georgia')
      ..addFont(rootBundle.load('assets/fonts/NotoSans-Regular.ttf'));
    await Future.wait(<Future<void>>[
      interfaceFont.load(),
      displayFont.load(),
    ]);
  });

  for (final Size size in <Size>[
    const Size(360, 900),
    const Size(1440, 900),
  ]) {
    testWidgets('landing visual smoke ${size.width.toInt()}px', (
      WidgetTester tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final CvHereController controller = CvHereController(
        backend: const UnconfiguredHostingBackend(),
        pdfScanner: const LocalPdfScanner(parser: _UnusedParser()),
      );
      addTearDown(controller.dispose);
      await controller.initialize();

      await tester.pumpWidget(
        RepaintBoundary(
          key: const Key('visual-capture'),
          child: CvHereApp(
            config: const AppConfig(
              supabaseUrl: '',
              supabasePublishableKey: '',
              demoMode: false,
              siteOrigin: 'https://cvhere.me',
              scannerApiUrl: '',
              pythonScannerEnabled: false,
            ),
            controller: controller,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1300));

      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(const Key('visual-capture')),
        matchesGoldenFile(
          'goldens/landing_${size.width.toInt()}.png',
        ),
      );

      final Finder insights = find.byKey(const Key('landing-insights-preview'));
      await tester.scrollUntilVisible(
        insights,
        700,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(
        tester.element(insights),
        alignment: 0.08,
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(const Key('visual-capture')),
        matchesGoldenFile(
          'goldens/landing_insights_${size.width.toInt()}.png',
        ),
      );

      final Finder referral = find.byKey(const Key('landing-referral-section'));
      await tester.scrollUntilVisible(
        referral,
        700,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(
        tester.element(referral),
        alignment: 0.05,
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(const Key('visual-capture')),
        matchesGoldenFile(
          'goldens/landing_referral_${size.width.toInt()}.png',
        ),
      );

      final Finder feedback = find.byKey(const Key('landing-feedback-section'));
      await tester.scrollUntilVisible(
        feedback,
        700,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(
        tester.element(feedback),
        alignment: 0.02,
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(const Key('visual-capture')),
        matchesGoldenFile(
          'goldens/landing_feedback_${size.width.toInt()}.png',
        ),
      );

      final Finder footer = find.byKey(const Key('footer-talk-to-developer'));
      await tester.scrollUntilVisible(
        footer,
        700,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(
        tester.element(footer),
        alignment: 0.65,
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(const Key('visual-capture')),
        matchesGoldenFile(
          'goldens/landing_footer_${size.width.toInt()}.png',
        ),
      );
    });
  }
}

class _UnusedParser implements PdfDocumentParser {
  const _UnusedParser();

  @override
  Future<PdfParserSession> open(
    Uint8List bytes, {
    required String sourceName,
    PdfScanCancellationToken? cancellationToken,
  }) {
    throw UnimplementedError('The landing visual never scans a PDF.');
  }
}
