import '../models/resume_draft.dart';
import '../models/score_result.dart';

class ScoreEngine {
  ScoreEngine._();

  static const Set<String> _stopWords = <String>{
    'a',
    'an',
    'and',
    'are',
    'as',
    'at',
    'be',
    'by',
    'for',
    'from',
    'in',
    'is',
    'it',
    'of',
    'on',
    'or',
    'our',
    'that',
    'the',
    'their',
    'this',
    'to',
    'we',
    'will',
    'with',
    'you',
    'your',
  };

  static ScoreResult evaluate(ResumeDraft draft) => evaluateQuality(draft);

  static ScoreResult evaluateQuality(ResumeDraft draft) {
    final String confirmedText = _confirmedText(draft);
    final int completeness = _bounded(
      (draft.fullName.trim().isNotEmpty ? 10 : 0) +
          (draft.role.trim().isNotEmpty ? 10 : 0) +
          (_looksLikeEmail(draft.email) ? 10 : 0) +
          (draft.phone.trim().length >= 7 ? 5 : 0) +
          (draft.location.trim().isNotEmpty ? 5 : 0) +
          (draft.summary.trim().length >= 60 ? 15 : 5) +
          (draft.skills.length >= 4 ? 15 : draft.skills.length * 3) +
          (draft.experiences.any((ResumeExperience item) => !item.isEmpty)
              ? 20
              : 0) +
          (draft.education.any((ResumeEducation item) => !item.isEmpty)
              ? 10
              : 0),
    );

    final int clarity = _bounded(
      48 +
          (draft.summary.trim().length >= 70 ? 18 : 5) +
          (draft.summary.trim().length <= 220 ? 14 : 4) +
          (_hasActionLanguage(confirmedText) ? 14 : 5) +
          (_hasRepeatedSkills(draft.skills) ? -12 : 6),
    );

    final int evidenceImpact = _bounded(
      38 +
          (_containsNumber(confirmedText) ? 28 : 5) +
          (_hasActionLanguage(confirmedText) ? 22 : 8) +
          (draft.experiences.any(
            (ResumeExperience item) => item.highlights.isNotEmpty,
          )
              ? 8
              : 2),
    );

    final String candidateText = <String>[
      draft.summary,
      ...draft.skills,
      ...draft.experiences.expand(
        (ResumeExperience item) => <String>[
          item.role,
          item.organization,
          ...item.highlights,
        ],
      ),
    ].join(' ').toLowerCase();
    final List<String> roleTerms = _contentTokens(draft.role);
    final bool roleAppearsInContent = roleTerms.isEmpty ||
        roleTerms.any((String term) => candidateText.contains(term));
    final int roleFocus = _bounded(
      45 +
          (draft.role.trim().isNotEmpty ? 20 : 0) +
          (draft.skills.length >= 5 ? 18 : draft.skills.length * 3) +
          (roleAppearsInContent ? 12 : 0),
    );

    final int consistencyTrust = _bounded(
      55 +
          (_looksLikeEmail(draft.email) ? 14 : 0) +
          (!_hasRepeatedSkills(draft.skills) ? 12 : 0) +
          (draft.fullName.trim().split(RegExp(r'\s+')).length >= 2 ? 8 : 2) +
          (draft.summary.trim().endsWith('.') ? 8 : 3),
    );

    final int overall = ((evidenceImpact * 0.25) +
            (clarity * 0.20) +
            (roleFocus * 0.20) +
            (completeness * 0.20) +
            (consistencyTrust * 0.15))
        .round();

    final List<ScoreSuggestion> suggestions = <ScoreSuggestion>[];
    if (!_containsNumber(confirmedText)) {
      suggestions.add(
        const ScoreSuggestion(
          title: 'Add a measurable or observable result',
          explanation:
              'Answer one evidence question first. CVHere will not invent a number for you.',
          estimatedGain: 6,
          needsEvidence: true,
        ),
      );
    }
    if (!_hasActionLanguage(confirmedText)) {
      suggestions.add(
        const ScoreSuggestion(
          title: 'Lead with what you changed',
          explanation:
              'Use a confirmed action and outcome instead of a responsibility-only statement.',
          estimatedGain: 4,
          needsEvidence: true,
        ),
      );
    }
    if (draft.summary.trim().length < 60) {
      suggestions.add(
        const ScoreSuggestion(
          title: 'Complete a focused professional summary',
          explanation:
              'Use two or three lines that connect your target role to real experience.',
          estimatedGain: 5,
        ),
      );
    }
    if (draft.skills.length < 5) {
      suggestions.add(
        const ScoreSuggestion(
          title: 'Confirm more role-relevant skills',
          explanation:
              'Add only skills you can support with work, study, projects, or certification.',
          estimatedGain: 3,
          needsEvidence: true,
        ),
      );
    }
    if (!draft.experiences.any((ResumeExperience item) => !item.isEmpty)) {
      suggestions.add(
        const ScoreSuggestion(
          title: 'Add one verified experience or project',
          explanation:
              'Internships, coursework, volunteering and independent projects can count when the details are true.',
          estimatedGain: 7,
          needsEvidence: true,
        ),
      );
    }
    if (!_looksLikeEmail(draft.email)) {
      suggestions.add(
        const ScoreSuggestion(
          title: 'Use a complete professional email',
          explanation:
              'This is a deterministic contact and parseability check.',
          estimatedGain: 3,
        ),
      );
    }
    if (suggestions.length < 3) {
      suggestions.add(
        const ScoreSuggestion(
          title: 'Add a target job for a separate match score',
          explanation:
              'CV Quality stays independent; Job Match appears only after you provide a real job description.',
          estimatedGain: 0,
        ),
      );
    }

    return ScoreResult(
      kind: ScoreKind.cvQuality,
      title: 'CV Quality',
      subtitle: 'Document strength, independent of any one vacancy',
      overall: overall,
      metrics: <ScoreMetric>[
        ScoreMetric(
          label: 'Evidence & impact',
          value: evidenceImpact,
          weight: 25,
          explanation: 'Confirmed outcomes, ownership and result language',
        ),
        ScoreMetric(
          label: 'Clarity & readability',
          value: clarity,
          weight: 20,
          explanation: 'Focused wording, useful length and low repetition',
        ),
        ScoreMetric(
          label: 'Role focus',
          value: roleFocus,
          weight: 20,
          explanation: 'Target role and relevant skills are easy to find',
        ),
        ScoreMetric(
          label: 'Completeness & parseability',
          value: completeness,
          weight: 20,
          explanation: 'Required contact details and structured content',
        ),
        ScoreMetric(
          label: 'Consistency & trust',
          value: consistencyTrust,
          weight: 15,
          explanation: 'Consistent details with no unconfirmed AI claims',
        ),
      ],
      suggestions: suggestions,
    );
  }

  static ScoreResult evaluateJobMatch(
    ResumeDraft draft,
    String jobDescription,
  ) {
    if (jobDescription.trim().length < 40) {
      return ScoreResult.unavailable(
        kind: ScoreKind.jobMatch,
        title: 'Job Match',
        subtitle: 'Add a real job description to unlock this score',
      );
    }

    final String normalizedJob = _normalize(jobDescription);
    final String candidateText = _normalize(
      _confirmedText(draft),
    );
    final Set<String> jobTerms = _contentTokens(normalizedJob).toSet();
    final Set<String> candidateTerms = _contentTokens(candidateText).toSet();
    final Set<String> matchedTerms = jobTerms.intersection(candidateTerms);
    final double overlap = jobTerms.isEmpty
        ? 0.0
        : (matchedTerms.length / jobTerms.length).clamp(0.0, 1.0).toDouble();

    final int matchedSkills = draft.skills
        .where(
          (String skill) => normalizedJob.contains(_normalize(skill)),
        )
        .length;
    final double skillRatio = draft.skills.isEmpty
        ? 0.0
        : (matchedSkills / draft.skills.length).clamp(0.0, 1.0).toDouble();
    final int skillEvidence = _bounded(28 + (skillRatio * 72).round());

    final int responsibilities = _bounded(
      32 +
          (overlap * 48).round() +
          (_hasActionLanguage(draft.summary) ? 20 : 6),
    );

    final bool jobMentionsQualification = <String>[
      'degree',
      'bachelor',
      'master',
      'certification',
      'diploma',
    ].any(normalizedJob.contains);
    final bool hasEducation =
        draft.education.any((ResumeEducation item) => !item.isEmpty);
    final int qualifications = jobMentionsQualification
        ? hasEducation
            ? 82
            : 45
        : 82;

    const List<String> seniorityTerms = <String>[
      'senior',
      'lead',
      'manager',
      'head',
      'director',
    ];
    final List<String> requestedSeniority =
        seniorityTerms.where(normalizedJob.contains).toList();
    final bool seniorityMatch = requestedSeniority.isEmpty ||
        requestedSeniority.any(candidateText.contains);
    final int seniorityScope = requestedSeniority.isEmpty
        ? 78
        : seniorityMatch
            ? 92
            : 46;

    final int terminology = _bounded(25 + (overlap * 75).round());
    final int overall = ((skillEvidence * 0.35) +
            (responsibilities * 0.30) +
            (qualifications * 0.20) +
            (seniorityScope * 0.10) +
            (terminology * 0.05))
        .round();

    final List<String> missingTerms = jobTerms
        .difference(candidateTerms)
        .where((String term) => term.length >= 5)
        .take(3)
        .toList();
    final List<ScoreSuggestion> suggestions = <ScoreSuggestion>[];
    if (matchedSkills < 2) {
      suggestions.add(
        const ScoreSuggestion(
          title: 'Connect confirmed skills to the target job',
          explanation:
              'Use the Proof Interview to find a real project or result for each relevant skill.',
          estimatedGain: 7,
          needsEvidence: true,
        ),
      );
    }
    if (missingTerms.isNotEmpty) {
      suggestions.add(
        ScoreSuggestion(
          title: 'Review missing job language',
          explanation:
              'Check whether you can honestly support: ${missingTerms.join(', ')}. Missing terms are never added automatically.',
          estimatedGain: 5,
          needsEvidence: true,
        ),
      );
    }
    if (!seniorityMatch) {
      suggestions.add(
        const ScoreSuggestion(
          title: 'Show the scope expected at this seniority',
          explanation:
              'Confirm ownership, team size, decision-making, or scale before changing the CV.',
          estimatedGain: 5,
          needsEvidence: true,
        ),
      );
    }
    if (suggestions.length < 3) {
      suggestions.add(
        const ScoreSuggestion(
          title: 'Mirror useful terminology without stuffing keywords',
          explanation:
              'Rephrase only where the job language accurately describes your confirmed work.',
          estimatedGain: 2,
        ),
      );
    }

    return ScoreResult(
      kind: ScoreKind.jobMatch,
      title: 'Job Match',
      subtitle: 'Evidence coverage for the job description you supplied',
      overall: overall,
      metrics: <ScoreMetric>[
        ScoreMetric(
          label: 'Must-have skill evidence',
          value: skillEvidence,
          weight: 35,
          explanation: '$matchedSkills confirmed skills appear in the job text',
        ),
        ScoreMetric(
          label: 'Responsibilities & outcomes',
          value: responsibilities,
          weight: 30,
          explanation: 'Relevant action and outcome evidence',
        ),
        ScoreMetric(
          label: 'Qualifications',
          value: qualifications,
          weight: 20,
          explanation: jobMentionsQualification
              ? 'The role includes education or certification requirements to verify'
              : 'No explicit qualification gate detected',
        ),
        ScoreMetric(
          label: 'Seniority & scope',
          value: seniorityScope,
          weight: 10,
          explanation: 'Leadership, ownership and scale language',
        ),
        ScoreMetric(
          label: 'Terminology',
          value: terminology,
          weight: 5,
          explanation: '${matchedTerms.length} meaningful terms overlap',
        ),
      ],
      suggestions: suggestions,
    );
  }

  static bool _looksLikeEmail(String value) {
    return value.contains('@') && value.contains('.');
  }

  static String _confirmedText(ResumeDraft draft) {
    return <String>[
      draft.role,
      draft.summary,
      ...draft.skills,
      ...draft.experiences.expand(
        (ResumeExperience item) => <String>[
          item.role,
          item.organization,
          item.location,
          ...item.highlights,
        ],
      ),
      ...draft.education.expand(
        (ResumeEducation item) => <String>[
          item.credential,
          item.institution,
        ],
      ),
    ].join(' ');
  }

  static bool _containsNumber(String value) {
    return RegExp(r'\d').hasMatch(value);
  }

  static bool _hasRepeatedSkills(List<String> skills) {
    final List<String> normalized = skills.map(_normalize).toList();
    return normalized.toSet().length != normalized.length;
  }

  static bool _hasActionLanguage(String value) {
    final String normalized = value.toLowerCase();
    return <String>[
      'built',
      'created',
      'improved',
      'led',
      'designed',
      'delivered',
      'increased',
      'reduced',
      'launched',
      'managed',
      'developed',
    ].any(normalized.contains);
  }

  static String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[,.;:()\[\]{}!?/\\|"“”]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static List<String> _contentTokens(String value) {
    return _normalize(value)
        .split(' ')
        .where((String token) => token.length >= 3)
        .where((String token) => !_stopWords.contains(token))
        .toList();
  }

  static int _bounded(int value) => value.clamp(0, 100).toInt();
}
