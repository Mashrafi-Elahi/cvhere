import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:resume_me/src/models/resume_draft.dart';
import 'package:resume_me/src/models/resume_template.dart';

void main() {
  group('ResumeDraft JSON schema', () {
    test('round-trips a current structured draft', () {
      final ResumeDraft original = ResumeDraft.sample().copyWith(
        templateId: ResumeTemplateId.graduate,
      );

      final ResumeDraft restored = ResumeDraft.fromJson(
        Map<String, dynamic>.from(original.toJson()),
      );

      expect(restored.schemaVersion, ResumeDraft.currentSchemaVersion);
      expect(restored.templateId, ResumeTemplateId.graduate);
      expect(restored.fullName, original.fullName);
      expect(restored.skills, original.skills);
      expect(restored.experiences.single.highlights,
          original.experiences.single.highlights);
    });

    test('migrates a legacy draft without a schema or template', () {
      final Map<String, dynamic> legacy =
          Map<String, dynamic>.from(ResumeDraft.sample().toJson())
            ..remove('schemaVersion')
            ..remove('templateId');
      final Map<String, dynamic> before =
          jsonDecode(jsonEncode(legacy)) as Map<String, dynamic>;

      final ResumeDraft restored = ResumeDraft.fromJson(legacy);

      expect(restored.schemaVersion, ResumeDraft.currentSchemaVersion);
      expect(restored.templateId, ResumeTemplateId.editorial);
      expect(restored.fullName, 'Nusrat Jahan');
      expect(legacy, before);
    });

    test('rejects a newer schema without mutating the source JSON', () {
      final Map<String, dynamic> future =
          Map<String, dynamic>.from(ResumeDraft.sample().toJson())
            ..['schemaVersion'] = ResumeDraft.currentSchemaVersion + 1;
      final Map<String, dynamic> before = Map<String, dynamic>.from(future);

      expect(
        () => ResumeDraft.fromJson(future),
        throwsA(
          isA<UnsupportedSchemaVersionException>().having(
            (UnsupportedSchemaVersionException error) => error.version,
            'version',
            ResumeDraft.currentSchemaVersion + 1,
          ),
        ),
      );
      expect(future, before);
    });

    test('copies input JSON collections including nested highlights', () {
      final Map<String, dynamic> source =
          Map<String, dynamic>.from(ResumeDraft.sample().toJson());
      final ResumeDraft restored = ResumeDraft.fromJson(source);

      (source['skills'] as List<Object?>)[0] = 'Mutated skill';
      final Map<Object?, Object?> experience =
          (source['experiences'] as List<Object?>).first
              as Map<Object?, Object?>;
      (experience['highlights'] as List<Object?>)[0] = 'Mutated highlight';

      expect(restored.skills.first, 'User Research');
      expect(
        restored.experiences.first.highlights.first,
        startsWith('User interviews'),
      );
    });

    test('exports detached JSON collections including nested highlights', () {
      final ResumeDraft draft = ResumeDraft.sample();
      final Map<String, Object?> exported = draft.toJson();

      (exported['skills'] as List<String>)[0] = 'Mutated skill';
      final Map<String, Object?> experience =
          (exported['experiences'] as List<Map<String, Object?>>).first;
      (experience['highlights'] as List<String>)[0] = 'Mutated highlight';

      expect(draft.skills.first, 'User Research');
      expect(
        draft.experiences.first.highlights.first,
        startsWith('User interviews'),
      );
    });
  });
}
