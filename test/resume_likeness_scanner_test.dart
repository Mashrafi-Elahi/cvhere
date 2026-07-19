import 'package:flutter_test/flutter_test.dart';
import 'package:resume_me/src/services/pdf_scanning/pdf_scan_models.dart';
import 'package:resume_me/src/services/pdf_scanning/resume_likeness_scanner.dart';

void main() {
  const scanner = ResumeLikenessScanner();

  test('classifies an English resume using independent evidence', () {
    final result = scanner.scan('''
Ayesha Rahman
ayesha.rahman@example.com | +880 1700 000000

Professional Experience
Flutter Developer at Example Studio

Education
BSc in Computer Science

Skills
Dart, Flutter, REST APIs

Projects
Built a local-first portfolio application.
''');

    expect(result.decision, ResumeLikenessDecision.likelyResume);
    expect(result.matchedCategories, containsAll(['email', 'experience']));
    expect(result.reasons, isNotEmpty);
  });

  test('recognizes ordinary Bangla resume evidence', () {
    final result = scanner.scan('''
আয়েশা রহমান
+৮৮০ ১৭০০ ০০০০০০

জীবনবৃত্তান্ত
অভিজ্ঞতা
ফ্লাটার ডেভেলপার

শিক্ষাগত যোগ্যতা
কম্পিউটার সায়েন্স

প্রযুক্তিগত দক্ষতা
ডার্ট, ফ্লাটার
''');

    expect(result.decision, ResumeLikenessDecision.likelyResume);
    expect(
      result.matchedCategories,
      containsAll([
        'phone',
        'experience',
        'education',
        'skills',
        'resume term',
      ]),
    );
  });

  test('unusual headings produce an owner-confirmable result, not a block', () {
    final result = scanner.scan('''
Rafi Ahmed
rafi@example.com | +880 1812 345678

Selected things I have shipped
Project Atlas - designed and delivered a mobile application.

Learning
Computer Science, Example University
''');

    expect(result.decision, isNot(ResumeLikenessDecision.unlikelyResume));
    expect(result.reasons, isNotEmpty);
  });

  test('long unrelated prose is unlikely to be a resume', () {
    final result = scanner.scan(
      List.filled(
        8,
        'This essay discusses seasonal rainfall, river systems, agricultural planning, and regional weather observations.',
      ).join(' '),
    );

    expect(result.decision, ResumeLikenessDecision.unlikelyResume);
    expect(result.reasons.last, contains('does not contain enough'));
  });

  test('missing extractable text remains uncertain for owner confirmation', () {
    final result = scanner.scan('  \u0000  ');

    expect(result.decision, ResumeLikenessDecision.uncertain);
    expect(result.reasons.single, contains('scanned resume'));
  });
}
