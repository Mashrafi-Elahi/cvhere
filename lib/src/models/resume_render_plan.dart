import 'resume_draft.dart';
import 'resume_template.dart';

class ResumeRenderPlan {
  ResumeRenderPlan({
    required this.templateId,
    required Iterable<ResumeSection> sections,
  }) : sections = List<ResumeSection>.unmodifiable(sections);

  factory ResumeRenderPlan.fromDraft({
    required ResumeDraft draft,
    required ResumeTemplate template,
  }) {
    return ResumeRenderPlan(
      templateId: template.id,
      sections: template.sectionOrder.where(
        (ResumeSection section) => _sectionHasContent(section, draft),
      ),
    );
  }

  final ResumeTemplateId templateId;
  final List<ResumeSection> sections;

  bool hasGapAfter(int index) => index >= 0 && index < sections.length - 1;
}

bool _sectionHasContent(ResumeSection section, ResumeDraft draft) {
  switch (section) {
    case ResumeSection.summary:
      return draft.summary.trim().isNotEmpty;
    case ResumeSection.experience:
      return draft.experiences.any((ResumeExperience item) => !item.isEmpty);
    case ResumeSection.education:
      return draft.education.any((ResumeEducation item) => !item.isEmpty);
    case ResumeSection.skills:
      return draft.skills.any((String item) => item.trim().isNotEmpty);
  }
}
