import 'package:flutter_test/flutter_test.dart';
import 'package:resume_me/src/models/resume_template.dart';
import 'package:resume_me/src/services/template_catalog.dart';

void main() {
  group('TemplateCatalog launch catalog', () {
    test('exposes exactly the three launch-ready free templates', () {
      final List<ResumeTemplate> templates = TemplateCatalog.launchTemplates;

      expect(templates, hasLength(3));
      expect(
        templates.map((ResumeTemplate template) => template.id),
        <ResumeTemplateId>[
          ResumeTemplateId.editorial,
          ResumeTemplateId.essential,
          ResumeTemplateId.graduate,
        ],
      );
    });

    test('puts graduate education before experience', () {
      final ResumeTemplate graduate =
          TemplateCatalog.resolve(ResumeTemplateId.graduate);

      expect(
        graduate.sectionOrder.indexOf(ResumeSection.education),
        lessThan(graduate.sectionOrder.indexOf(ResumeSection.experience)),
      );
    });
  });
}
