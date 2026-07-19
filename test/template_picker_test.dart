import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resume_me/src/models/resume_template.dart';
import 'package:resume_me/src/services/template_catalog.dart';
import 'package:resume_me/src/widgets/template_picker.dart';

void main() {
  for (final double width in <double>[360, 768, 1024, 1440]) {
    testWidgets('launch template picker lays out at ${width.toInt()} pixels',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(Size(width, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: width,
              child: TemplatePicker(
                templates: TemplateCatalog.launchTemplates,
                selectedId: ResumeTemplateId.editorial,
                onSelected: (_) {},
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Editorial'), findsOneWidget);
      expect(find.text('Essential'), findsOneWidget);
      expect(find.text('Graduate'), findsOneWidget);
    });
  }

  testWidgets('selecting a launch template reports its template ID',
      (WidgetTester tester) async {
    ResumeTemplateId selected = ResumeTemplateId.editorial;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 1000,
            child: TemplatePicker(
              templates: TemplateCatalog.launchTemplates,
              selectedId: selected,
              onSelected: (ResumeTemplateId value) => selected = value,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Editorial'), findsOneWidget);
    expect(find.text('Essential'), findsOneWidget);
    expect(find.text('Graduate'), findsOneWidget);

    await tester.tap(find.text('Graduate'));

    expect(selected, ResumeTemplateId.graduate);
  });
}
