import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resume_me/src/screens/home_page.dart';
import 'package:resume_me/src/services/document_service.dart';

void main() {
  final ResumeDocumentActions actions = ResumeDocumentActions(
    download: (_) async => DocumentActionResult.completed,
    print: (_) async => DocumentActionResult.cancelled,
    share: (_) async => DocumentActionResult.unsupported,
  );

  for (final double width in <double>[360, 768, 1024, 1440]) {
    testWidgets('HomePage has no first-frame layout exception at $width pixels',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(Size(width, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(home: HomePage(documentActions: actions)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(tester.takeException(), isNull);
    });
  }
}
