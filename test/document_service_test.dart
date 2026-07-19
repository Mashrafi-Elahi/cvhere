import 'package:flutter_test/flutter_test.dart';
import 'package:resume_me/src/models/resume_draft.dart';
import 'package:resume_me/src/models/resume_template.dart';
import 'package:resume_me/src/services/document_service.dart';

void main() {
  group('DocumentService', () {
    test('builds a PDF for every launch template', () async {
      for (final ResumeTemplateId templateId in ResumeTemplateId.values) {
        final bytes = await DocumentService.buildResume(
          ResumeDraft.sample().copyWith(templateId: templateId),
        );

        expect(bytes, hasLength(greaterThan(100)));
        expect(bytes.take(4), orderedEquals(<int>[37, 80, 68, 70]));
      }
    });

    test('omits empty optional sections without failing PDF generation',
        () async {
      const ResumeDraft empty = ResumeDraft(
        username: '',
        fullName: '',
        role: '',
        email: '',
        phone: '',
        location: '',
        summary: '',
        skills: <String>[],
      );

      final bytes = await DocumentService.buildResume(empty);

      expect(bytes.take(4), orderedEquals(<int>[37, 80, 68, 70]));
    });
  });
}
