import 'package:flutter_test/flutter_test.dart';
import 'package:resume_me/src/models/resume_draft.dart';
import 'package:resume_me/src/models/resume_render_plan.dart';
import 'package:resume_me/src/models/resume_template.dart';
import 'package:resume_me/src/services/template_catalog.dart';

void main() {
  group('ResumeRenderPlan', () {
    test('preserves the selected template identity and section order', () {
      final ResumeDraft draft = ResumeDraft.sample().copyWith(
        templateId: ResumeTemplateId.graduate,
      );
      final ResumeTemplate template = TemplateCatalog.resolve(draft.templateId);

      final ResumeRenderPlan plan = ResumeRenderPlan.fromDraft(
        draft: draft,
        template: template,
      );

      expect(plan.templateId, ResumeTemplateId.graduate);
      expect(
        plan.sections,
        <ResumeSection>[
          ResumeSection.summary,
          ResumeSection.education,
          ResumeSection.skills,
          ResumeSection.experience,
        ],
      );
    });

    test('omits whitespace-only and empty sections', () {
      const ResumeDraft draft = ResumeDraft(
        username: '',
        fullName: '',
        role: '',
        email: '',
        phone: '',
        location: '',
        summary: '  ',
        skills: <String>[' ', ''],
        experiences: <ResumeExperience>[
          ResumeExperience(
            role: ' ',
            organization: '',
            dateRange: '',
            location: '',
            highlights: <String>[' '],
          ),
        ],
        education: <ResumeEducation>[
          ResumeEducation(credential: '', institution: ' ', date: ''),
        ],
      );

      final ResumeRenderPlan plan = ResumeRenderPlan.fromDraft(
        draft: draft,
        template: TemplateCatalog.resolve(draft.templateId),
      );

      expect(plan.sections, isEmpty);
    });

    test('adds one shared gap only between visible sections', () {
      final ResumeRenderPlan plan = ResumeRenderPlan.fromDraft(
        draft: ResumeDraft.sample(),
        template: TemplateCatalog.resolve(ResumeTemplateId.editorial),
      );

      expect(plan.sections, hasLength(4));
      expect(plan.hasGapAfter(0), isTrue);
      expect(plan.hasGapAfter(1), isTrue);
      expect(plan.hasGapAfter(2), isTrue);
      expect(plan.hasGapAfter(3), isFalse);
    });

    test('exposes an immutable section list', () {
      final ResumeRenderPlan plan = ResumeRenderPlan.fromDraft(
        draft: ResumeDraft.sample(),
        template: TemplateCatalog.resolve(ResumeTemplateId.editorial),
      );

      expect(
        () => plan.sections.add(ResumeSection.summary),
        throwsUnsupportedError,
      );
    });
  });
}
