import 'resume_template.dart';

class UnsupportedSchemaVersionException implements Exception {
  const UnsupportedSchemaVersionException(this.version);

  final int version;

  @override
  String toString() => 'Unsupported schema version: $version';
}

class ResumeExperience {
  const ResumeExperience({
    required this.role,
    required this.organization,
    required this.dateRange,
    required this.location,
    required this.highlights,
  });

  final String role;
  final String organization;
  final String dateRange;
  final String location;
  final List<String> highlights;

  bool get isEmpty =>
      role.trim().isEmpty &&
      organization.trim().isEmpty &&
      dateRange.trim().isEmpty &&
      location.trim().isEmpty &&
      highlights.every((String item) => item.trim().isEmpty);

  Map<String, Object?> toJson() => <String, Object?>{
        'role': role,
        'organization': organization,
        'dateRange': dateRange,
        'location': location,
        'highlights': List<String>.of(highlights, growable: false),
      };

  factory ResumeExperience.fromJson(Map<String, dynamic> json) {
    return ResumeExperience(
      role: _requiredString(json, 'role'),
      organization: _requiredString(json, 'organization'),
      dateRange: _requiredString(json, 'dateRange'),
      location: _requiredString(json, 'location'),
      highlights: _stringList(json, 'highlights'),
    );
  }
}

class ResumeEducation {
  const ResumeEducation({
    required this.credential,
    required this.institution,
    required this.date,
  });

  final String credential;
  final String institution;
  final String date;

  bool get isEmpty =>
      credential.trim().isEmpty &&
      institution.trim().isEmpty &&
      date.trim().isEmpty;

  Map<String, Object?> toJson() => <String, Object?>{
        'credential': credential,
        'institution': institution,
        'date': date,
      };

  factory ResumeEducation.fromJson(Map<String, dynamic> json) {
    return ResumeEducation(
      credential: _requiredString(json, 'credential'),
      institution: _requiredString(json, 'institution'),
      date: _requiredString(json, 'date'),
    );
  }
}

class ResumeDraft {
  static const int currentSchemaVersion = 1;

  const ResumeDraft({
    this.templateId = ResumeTemplateId.editorial,
    required this.username,
    required this.fullName,
    required this.role,
    required this.email,
    required this.phone,
    required this.location,
    required this.summary,
    required this.skills,
    this.experiences = const <ResumeExperience>[],
    this.education = const <ResumeEducation>[],
  });

  factory ResumeDraft.sample() {
    return const ResumeDraft(
      username: 'nusratjahan',
      fullName: 'Nusrat Jahan',
      role: 'Junior Product Designer',
      email: 'nusrat.jahan@email.com',
      phone: '+880 17 0000 0000',
      location: 'Dhaka, Bangladesh',
      summary:
          'Junior product designer focused on clear mobile experiences for students and early-stage teams.',
      skills: <String>[
        'User Research',
        'UI/UX Design',
        'Figma',
        'Prototyping',
      ],
      experiences: <ResumeExperience>[
        ResumeExperience(
          role: 'Product Design Intern',
          organization: 'Dhaka Product Studio',
          dateRange: 'Jan 2025 - Jun 2025',
          location: 'Dhaka, Bangladesh',
          highlights: <String>[
            'User interviews and journey mapping for a mobile onboarding project.',
            'Wireframes and Figma prototypes shared with engineering teammates.',
          ],
        ),
      ],
      education: <ResumeEducation>[
        ResumeEducation(
          credential: 'BSc in Computer Science and Engineering',
          institution: 'University in Bangladesh',
          date: 'Expected 2026',
        ),
      ],
    );
  }

  factory ResumeDraft.fromJson(Map<String, dynamic> source) {
    Map<String, dynamic> json = Map<String, dynamic>.from(source);
    int version = _sourceSchemaVersion(json);
    if (version < 0) {
      throw const FormatException('schemaVersion must not be negative.');
    }
    if (version > currentSchemaVersion) {
      throw UnsupportedSchemaVersionException(version);
    }

    while (version < currentSchemaVersion) {
      json = _migrate(json, version);
      version = _sourceSchemaVersion(json);
    }

    final ResumeTemplateId? templateId = ResumeTemplateIdValue.tryParse(
      _requiredString(json, 'templateId'),
    );
    if (templateId == null) {
      throw FormatException('Unknown templateId: ${json['templateId']}.');
    }

    return ResumeDraft(
      templateId: templateId,
      username: _requiredString(json, 'username'),
      fullName: _requiredString(json, 'fullName'),
      role: _requiredString(json, 'role'),
      email: _requiredString(json, 'email'),
      phone: _requiredString(json, 'phone'),
      location: _requiredString(json, 'location'),
      summary: _requiredString(json, 'summary'),
      skills: _stringList(json, 'skills'),
      experiences: _experienceList(json, 'experiences'),
      education: _educationList(json, 'education'),
    );
  }

  int get schemaVersion => currentSchemaVersion;
  final ResumeTemplateId templateId;
  final String username;
  final String fullName;
  final String role;
  final String email;
  final String phone;
  final String location;
  final String summary;
  final List<String> skills;
  final List<ResumeExperience> experiences;
  final List<ResumeEducation> education;

  Map<String, Object?> toJson() => <String, Object?>{
        'schemaVersion': currentSchemaVersion,
        'templateId': templateId.value,
        'username': username,
        'fullName': fullName,
        'role': role,
        'email': email,
        'phone': phone,
        'location': location,
        'summary': summary,
        'skills': List<String>.of(skills, growable: false),
        'experiences': experiences
            .map((ResumeExperience experience) => experience.toJson())
            .toList(growable: false),
        'education': education
            .map((ResumeEducation education) => education.toJson())
            .toList(growable: false),
      };

  ResumeDraft copyWith({
    ResumeTemplateId? templateId,
    String? username,
    String? fullName,
    String? role,
    String? email,
    String? phone,
    String? location,
    String? summary,
    List<String>? skills,
    List<ResumeExperience>? experiences,
    List<ResumeEducation>? education,
  }) {
    return ResumeDraft(
      templateId: templateId ?? this.templateId,
      username: username ?? this.username,
      fullName: fullName ?? this.fullName,
      role: role ?? this.role,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      location: location ?? this.location,
      summary: summary ?? this.summary,
      skills: skills ?? this.skills,
      experiences: experiences ?? this.experiences,
      education: education ?? this.education,
    );
  }

  static int _sourceSchemaVersion(Map<String, dynamic> json) {
    final Object? rawVersion = json['schemaVersion'];
    if (rawVersion == null) return 0;
    if (rawVersion is! int) {
      throw const FormatException('schemaVersion must be an integer.');
    }
    return rawVersion;
  }

  static Map<String, dynamic> _migrate(
    Map<String, dynamic> json,
    int fromVersion,
  ) {
    switch (fromVersion) {
      case 0:
        return <String, dynamic>{
          ...json,
          'schemaVersion': 1,
          'templateId': json['templateId'] ?? ResumeTemplateId.editorial.value,
        };
      default:
        throw UnsupportedSchemaVersionException(fromVersion);
    }
  }
}

String _requiredString(Map<String, dynamic> json, String field) {
  final Object? value = json[field];
  if (value is! String) {
    throw FormatException('$field must be a string.');
  }
  return value;
}

List<String> _stringList(Map<String, dynamic> json, String field) {
  final Object? value = json[field] ?? const <Object?>[];
  if (value is! List || value.any((Object? item) => item is! String)) {
    throw FormatException('$field must be a list of strings.');
  }
  return List<String>.unmodifiable(value.cast<String>());
}

List<ResumeExperience> _experienceList(
  Map<String, dynamic> json,
  String field,
) {
  final Object? value = json[field] ?? const <Object?>[];
  if (value is! List) {
    throw FormatException('$field must be a list.');
  }
  return List<ResumeExperience>.unmodifiable(
    value.map((Object? item) {
      if (item is! Map) {
        throw FormatException('$field items must be objects.');
      }
      return ResumeExperience.fromJson(Map<String, dynamic>.from(item));
    }),
  );
}

List<ResumeEducation> _educationList(
  Map<String, dynamic> json,
  String field,
) {
  final Object? value = json[field] ?? const <Object?>[];
  if (value is! List) {
    throw FormatException('$field must be a list.');
  }
  return List<ResumeEducation>.unmodifiable(
    value.map((Object? item) {
      if (item is! Map) {
        throw FormatException('$field items must be objects.');
      }
      return ResumeEducation.fromJson(Map<String, dynamic>.from(item));
    }),
  );
}
