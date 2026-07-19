import 'package:flutter_test/flutter_test.dart';
import 'package:resume_me/src/models/resume_draft.dart';
import 'package:resume_me/src/models/score_result.dart';
import 'package:resume_me/src/services/score_engine.dart';

void main() {
  group('ScoreEngine', () {
    test('CV Quality is bounded and its weights total 100', () {
      final ScoreResult result =
          ScoreEngine.evaluateQuality(ResumeDraft.sample());

      expect(result.kind, ScoreKind.cvQuality);
      expect(result.isAvailable, isTrue);
      expect(result.overall, inInclusiveRange(0, 100));
      expect(
        result.metrics
            .fold<int>(0, (int sum, ScoreMetric item) => sum + item.weight),
        100,
      );
      for (final ScoreMetric metric in result.metrics) {
        expect(metric.value, inInclusiveRange(0, 100));
      }
    });

    test('rewards a quantified and action-oriented summary', () {
      final ResumeDraft base = ResumeDraft.sample().copyWith(
        summary: 'Product designer supporting digital product teams.',
        experiences: const <ResumeExperience>[],
      );
      final ScoreResult ordinary = ScoreEngine.evaluateQuality(base);
      final ScoreResult stronger = ScoreEngine.evaluateQuality(
        base.copyWith(
          summary:
              'Led product design for 12 releases and improved completion by 32% across a workflow used by 50,000 teams.',
        ),
      );

      expect(stronger.overall, greaterThan(ordinary.overall));
      expect(stronger.metrics.first.value,
          greaterThan(ordinary.metrics.first.value));
    });

    test('explains missing professional details', () {
      final ResumeDraft incomplete = ResumeDraft.sample().copyWith(
        email: 'not-an-email',
        summary: 'Designer',
        skills: <String>['Figma'],
      );
      final ScoreResult result = ScoreEngine.evaluateQuality(incomplete);

      expect(result.suggestions, isNotEmpty);
      expect(
        result.suggestions.any(
          (ScoreSuggestion item) => item.title.toLowerCase().contains('email'),
        ),
        isTrue,
      );
    });

    test('Job Match remains unavailable without a real vacancy', () {
      final ScoreResult result =
          ScoreEngine.evaluateJobMatch(ResumeDraft.sample(), 'Short text');

      expect(result.kind, ScoreKind.jobMatch);
      expect(result.isAvailable, isFalse);
      expect(result.metrics, isEmpty);
    });

    test('Job Match is weighted and bounded when a vacancy is supplied', () {
      final ScoreResult result = ScoreEngine.evaluateJobMatch(
        ResumeDraft.sample(),
        'We need a product designer who can lead user research, create Figma prototypes, collaborate with engineers and improve onboarding outcomes.',
      );

      expect(result.isAvailable, isTrue);
      expect(result.overall, inInclusiveRange(0, 100));
      expect(
        result.metrics
            .fold<int>(0, (int sum, ScoreMetric item) => sum + item.weight),
        100,
      );
    });

    test('confirmed role evidence improves Job Match', () {
      final ResumeDraft base = ResumeDraft.sample().copyWith(
        summary: 'I work on digital products.',
        skills: <String>['Communication'],
        experiences: const <ResumeExperience>[],
      );
      const String job =
          'We need a product designer who leads user research, builds Figma prototypes, collaborates with engineers, and improves onboarding conversion.';
      final ScoreResult weak = ScoreEngine.evaluateJobMatch(base, job);
      final ScoreResult stronger = ScoreEngine.evaluateJobMatch(
        base.copyWith(
          summary:
              'Led user research and designed Figma prototypes that improved onboarding conversion by 18%.',
          skills: <String>['Figma', 'User research', 'Prototyping'],
        ),
        job,
      );

      expect(stronger.overall, greaterThan(weak.overall));
    });
  });
}
