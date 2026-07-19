import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:resume_me/src/models/resume_draft.dart';
import 'package:resume_me/src/models/resume_template.dart';
import 'package:resume_me/src/services/document_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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

    test('renders long content across pages without layout failure', () async {
      final ResumeDraft longDraft = ResumeDraft.sample().copyWith(
        summary: List<String>.filled(
          35,
          'Long but truthful summary content used to exercise page wrapping.',
        ).join(' '),
        experiences: <ResumeExperience>[
          ResumeExperience(
            role: 'Engineer',
            organization: 'Local Team',
            dateRange: '2020 - 2026',
            location: 'Dhaka',
            highlights: List<String>.generate(
              120,
              (int index) =>
                  'Delivered documented project improvement ${index + 1}.',
            ),
          ),
        ],
      );

      final bytes = await DocumentService.buildResume(longDraft);

      expect(bytes.length, greaterThan(1000));
      expect(bytes.take(4), orderedEquals(<int>[37, 80, 68, 70]));
    });

    test('embeds offline Noto fonts for mixed Bangla content in every template',
        () async {
      const ResumeDraft mixedDraft = ResumeDraft(
        username: 'nash',
        fullName: 'নাশ রহমান',
        role: 'Flutter প্রকৌশলী',
        email: 'nash@example.com',
        phone: '+880 1700 000000',
        location: 'ঢাকা, Bangladesh',
        summary:
            'স্থানীয়ভাবে তৈরি একটি bilingual CV with verified project work.',
        experiences: <ResumeExperience>[
          ResumeExperience(
            role: 'সিনিয়র প্রকৌশলী',
            organization: 'CVHere',
            dateRange: '2024 - বর্তমান',
            location: 'ঢাকা',
            highlights: <String>[
              'বাংলা ও English তথ্য দিয়ে PDF export তৈরি করেছি।',
            ],
          ),
        ],
        education: <ResumeEducation>[
          ResumeEducation(
            credential: 'কম্পিউটার বিজ্ঞান স্নাতক',
            institution: 'ঢাকা বিশ্ববিদ্যালয়',
            date: '২০২৬',
          ),
        ],
        skills: <String>['Flutter', 'Dart', 'বাংলা'],
      );

      for (final ResumeTemplateId templateId in ResumeTemplateId.values) {
        final List<String> output = <String>[];
        final bytes = await runZoned<Future<List<int>>>(
          () => DocumentService.buildResume(
            mixedDraft.copyWith(templateId: templateId),
          ),
          zoneSpecification: ZoneSpecification(
            print: (
              Zone self,
              ZoneDelegate parent,
              Zone zone,
              String message,
            ) {
              output.add(message);
            },
          ),
        );
        final String pdfStructure = latin1.decode(bytes);

        expect(bytes.take(4), orderedEquals(<int>[37, 80, 68, 70]));
        expect(pdfStructure, contains('NotoSans'));
        expect(pdfStructure, contains('NotoSansBengali'));
        expect(pdfStructure, contains('NotoSansBengali-Bold'));
        expect(
          output.where(
            (String message) =>
                message.contains('no Unicode support') ||
                message.contains('Unable to find a font'),
          ),
          isEmpty,
          reason: 'Template $templateId emitted a missing-font warning.',
        );
      }
    });
  });
}
