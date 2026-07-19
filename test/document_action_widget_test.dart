import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resume_me/src/screens/home_page.dart';
import 'package:resume_me/src/services/document_service.dart';

void main() {
  testWidgets(
    'preview dialog shows progress, disables actions, and reports cancellation',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1024, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final Completer<DocumentActionResult> pending =
          Completer<DocumentActionResult>();
      var downloads = 0;
      final ResumeDocumentActions actions = ResumeDocumentActions(
        download: (_) {
          downloads++;
          return pending.future;
        },
        print: (_) async => DocumentActionResult.completed,
        share: (_) async => DocumentActionResult.completed,
      );

      await tester.pumpWidget(
        MaterialApp(home: HomePage(documentActions: actions)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      final Finder previewButton =
          find.widgetWithText(OutlinedButton, 'Preview').first;
      await tester.ensureVisible(previewButton);
      await tester.tap(previewButton);
      await tester.pump();

      final Finder dialog = find.byType(Dialog);
      expect(dialog, findsOneWidget);
      final Finder downloadButton = find.descendant(
        of: dialog,
        matching: find.widgetWithText(OutlinedButton, 'Download'),
      );
      final Finder printButton = find.descendant(
        of: dialog,
        matching: find.widgetWithText(OutlinedButton, 'Print'),
      );
      final Finder shareButton = find.descendant(
        of: dialog,
        matching: find.widgetWithText(FilledButton, 'Share to apps'),
      );

      await tester.tap(downloadButton);
      await tester.pump();

      expect(downloads, 1);
      expect(find.text('Preparing Download…'), findsOneWidget);
      expect(
        tester.widget<OutlinedButton>(downloadButton).onPressed,
        isNull,
      );
      expect(tester.widget<OutlinedButton>(printButton).onPressed, isNull);
      expect(tester.widget<FilledButton>(shareButton).onPressed, isNull);

      await tester.tap(downloadButton, warnIfMissed: false);
      expect(downloads, 1);

      pending.complete(DocumentActionResult.cancelled);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();

      expect(find.text('Download cancelled.'), findsWidgets);
      expect(find.text('Download completed.'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
