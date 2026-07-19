enum ResumeTemplateId { editorial, essential, graduate }

extension ResumeTemplateIdValue on ResumeTemplateId {
  String get value => switch (this) {
        ResumeTemplateId.editorial => 'editorial',
        ResumeTemplateId.essential => 'essential',
        ResumeTemplateId.graduate => 'graduate',
      };

  static ResumeTemplateId? tryParse(String value) =>
      ResumeTemplateId.values.where((ResumeTemplateId item) {
        return item.value == value;
      }).firstOrNull;
}

enum ResumeSection { summary, experience, education, skills }

enum ResumeHeaderStyle { editorial, essential, graduate }

class ResumeTemplate {
  const ResumeTemplate({
    required this.id,
    required this.name,
    required this.description,
    required this.accentHex,
    required this.headerStyle,
    required this.sectionOrder,
  });

  final ResumeTemplateId id;
  final String name;
  final String description;
  final String accentHex;
  final ResumeHeaderStyle headerStyle;
  final List<ResumeSection> sectionOrder;
}
