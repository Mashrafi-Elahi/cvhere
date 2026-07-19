import 'pdf_scan_models.dart';

class ResumeLikenessScanner {
  const ResumeLikenessScanner();

  static final RegExp _emailPattern = RegExp(
    r'\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}\b',
    caseSensitive: false,
  );
  static final RegExp _phoneCandidatePattern = RegExp(
    r'(?:^|[^\d])(\+?\d[\d\s().-]{6,}\d)(?:$|[^\d])',
    multiLine: true,
  );
  static final RegExp _nameLikePattern = RegExp(
    r"^[A-Za-z\u0980-\u09FF][A-Za-z\u0980-\u09FF .'-]*$",
    unicode: true,
  );

  static const Map<String, List<String>> _sectionTerms = {
    'experience': [
      'experience',
      'employment',
      'work history',
      'professional history',
      'অভিজ্ঞতা',
      'কর্মজীবন',
      'চাকরির অভিজ্ঞতা',
    ],
    'education': [
      'education',
      'academic background',
      'qualification',
      'শিক্ষা',
      'শিক্ষাগত যোগ্যতা',
    ],
    'skills': [
      'skill',
      'competenc',
      'expertise',
      'দক্ষতা',
      'প্রযুক্তিগত দক্ষতা',
    ],
    'projects': ['project', 'প্রকল্প'],
    'certifications': [
      'certification',
      'certificate',
      'training',
      'সনদ',
      'প্রশিক্ষণ',
    ],
    'summary': [
      'summary',
      'objective',
      'profile',
      'about me',
      'সারসংক্ষেপ',
      'উদ্দেশ্য',
      'প্রোফাইল',
      'আমার সম্পর্কে',
    ],
    'resume term': [
      'curriculum vitae',
      'résumé',
      'resume',
      'জীবনবৃত্তান্ত',
      'বায়োডাটা',
      'সিভি',
    ],
  };

  ResumeLikenessResult scan(String extractedText) {
    final normalized = extractedText
        .replaceAll('\u0000', ' ')
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .trim();
    if (normalized.isEmpty) {
      return ResumeLikenessResult(
        decision: ResumeLikenessDecision.uncertain,
        reasons: const [
          'No extractable text was found. This may be a scanned resume, so the owner must confirm it manually.',
        ],
        matchedCategories: const [],
      );
    }

    final lower = normalized.toLowerCase();
    final categories = <String>{};
    final reasons = <String>[];
    var score = 0.0;

    final hasEmail = _emailPattern.hasMatch(normalized);
    final hasPhone = _containsPhone(normalized);
    if (hasEmail) {
      categories.add('email');
      score += 2;
    }
    if (hasPhone) {
      categories.add('phone');
      score += 1.5;
    }

    for (final entry in _sectionTerms.entries) {
      if (_containsAny(lower, entry.value)) {
        categories.add(entry.key);
        score += entry.key == 'resume term' ? 1 : 1.5;
      }
    }

    if (_hasNameLikeHeading(normalized, lower)) {
      categories.add('name-like heading');
      score += 0.5;
    }

    final hasContact = hasEmail || hasPhone;
    final resumeSections = categories
        .where(
          (category) =>
              category != 'email' &&
              category != 'phone' &&
              category != 'name-like heading' &&
              category != 'resume term',
        )
        .length;
    final hasResumeTerm = categories.contains('resume term');

    final ResumeLikenessDecision decision;
    if ((hasContact && resumeSections >= 2) ||
        (resumeSections >= 4 && score >= 6) ||
        (hasResumeTerm && resumeSections >= 3)) {
      decision = ResumeLikenessDecision.likelyResume;
    } else if (score >= 2 || normalized.length < 160) {
      decision = ResumeLikenessDecision.uncertain;
    } else {
      decision = ResumeLikenessDecision.unlikelyResume;
    }

    if (hasContact) {
      reasons.add('Found contact-like information such as an email or phone.');
    }
    if (resumeSections > 0) {
      final sectionNames = categories
          .where(
            (category) =>
                category != 'email' &&
                category != 'phone' &&
                category != 'name-like heading' &&
                category != 'resume term',
          )
          .toList()
        ..sort();
      reasons.add('Found resume sections: ${sectionNames.join(', ')}.');
    }
    if (hasResumeTerm) {
      reasons.add('Found an explicit CV or resume term.');
    }

    switch (decision) {
      case ResumeLikenessDecision.likelyResume:
        reasons.add('The document contains several ordinary resume signals.');
      case ResumeLikenessDecision.uncertain:
        reasons.add(
          'Some resume evidence is present, but the owner should confirm the document before publishing.',
        );
      case ResumeLikenessDecision.unlikelyResume:
        reasons.add(
          'The extracted text does not contain enough ordinary resume signals.',
        );
    }

    final sortedCategories = categories.toList()..sort();
    return ResumeLikenessResult(
      decision: decision,
      reasons: reasons,
      matchedCategories: sortedCategories,
    );
  }

  bool _containsPhone(String text) {
    final normalizedDigits = text.replaceAllMapped(
      RegExp('[০-৯]'),
      (match) => '${match.group(0)!.codeUnitAt(0) - '০'.codeUnitAt(0)}',
    );
    for (final match in _phoneCandidatePattern.allMatches(normalizedDigits)) {
      final digits = match.group(1)!.replaceAll(RegExp(r'\D'), '');
      if (digits.length >= 8 && digits.length <= 15) {
        return true;
      }
    }
    return false;
  }

  bool _hasNameLikeHeading(String text, String lowerText) {
    final knownTerms = _sectionTerms.values.expand((terms) => terms);
    final lines = text
        .split(RegExp(r'[\r\n]+'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .take(8);
    for (final line in lines) {
      if (line.length > 60 ||
          line.contains('@') ||
          RegExp(r'\d').hasMatch(line)) {
        continue;
      }
      final words = line.split(RegExp(r'\s+'));
      final lowerLine = line.toLowerCase();
      if (words.length >= 2 &&
          words.length <= 5 &&
          _nameLikePattern.hasMatch(line) &&
          !knownTerms.any((term) => lowerLine.contains(term)) &&
          lowerText.contains(lowerLine)) {
        return true;
      }
    }
    return false;
  }

  bool _containsAny(String text, Iterable<String> terms) =>
      terms.any((term) => text.contains(term));
}
