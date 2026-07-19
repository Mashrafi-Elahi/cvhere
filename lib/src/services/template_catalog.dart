import '../models/resume_template.dart';

class TemplateCatalog {
  TemplateCatalog._();

  static const List<ResumeTemplate> _launchTemplates = <ResumeTemplate>[
    ResumeTemplate(
      id: ResumeTemplateId.editorial,
      name: 'Editorial',
      description: 'Elegant and balanced',
      accentHex: '#2457D6',
      headerStyle: ResumeHeaderStyle.editorial,
      sectionOrder: <ResumeSection>[
        ResumeSection.summary,
        ResumeSection.experience,
        ResumeSection.education,
        ResumeSection.skills,
      ],
    ),
    ResumeTemplate(
      id: ResumeTemplateId.essential,
      name: 'Essential',
      description: 'Simple and ATS-focused',
      accentHex: '#101B2D',
      headerStyle: ResumeHeaderStyle.essential,
      sectionOrder: <ResumeSection>[
        ResumeSection.summary,
        ResumeSection.experience,
        ResumeSection.education,
        ResumeSection.skills,
      ],
    ),
    ResumeTemplate(
      id: ResumeTemplateId.graduate,
      name: 'Graduate',
      description: 'Education and skills first',
      accentHex: '#16865C',
      headerStyle: ResumeHeaderStyle.graduate,
      sectionOrder: <ResumeSection>[
        ResumeSection.summary,
        ResumeSection.education,
        ResumeSection.skills,
        ResumeSection.experience,
      ],
    ),
  ];

  static List<ResumeTemplate> get launchTemplates => _launchTemplates;

  static ResumeTemplate resolve(ResumeTemplateId id) {
    return _launchTemplates.firstWhere(
      (ResumeTemplate template) => template.id == id,
      orElse: () => _launchTemplates.first,
    );
  }
}
