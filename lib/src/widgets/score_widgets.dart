import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../models/score_result.dart';

class OverallScoreBar extends StatelessWidget {
  const OverallScoreBar({
    required this.result,
    required this.onDetails,
    super.key,
  });

  final ScoreResult result;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    final String scoreText = result.isAvailable ? '${result.overall}' : '—';
    final String trailingText =
        result.isAvailable ? '${result.overall}/100' : 'Add target job';
    return Semantics(
      label: result.isAvailable
          ? '${result.title} ${result.overall} out of 100'
          : '${result.title} is unavailable. Add a target job description.',
      button: true,
      child: InkWell(
        onTap: onDetails,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: AppColors.softBlue,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFC9D7FF)),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color:
                      result.isAvailable ? AppColors.cobalt : AppColors.slate,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  scoreText,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            result.title,
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          trailingText,
                          style: const TextStyle(
                            color: AppColors.cobalt,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        minHeight: 6,
                        value: result.isAvailable ? result.overall / 100 : 0,
                        backgroundColor: const Color(0xFFDDE5FA),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          result.isAvailable
                              ? AppColors.cobalt
                              : AppColors.slate,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 7),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: AppColors.cobalt,
                size: 13,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DualScoreBars extends StatelessWidget {
  const DualScoreBars({
    required this.quality,
    required this.jobMatch,
    required this.onDetails,
    this.compact = false,
    super.key,
  });

  final ScoreResult quality;
  final ScoreResult jobMatch;
  final VoidCallback onDetails;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final List<Widget> bars = <Widget>[
      OverallScoreBar(result: quality, onDetails: onDetails),
      OverallScoreBar(result: jobMatch, onDetails: onDetails),
    ];
    if (compact) {
      return Column(
        children: <Widget>[
          bars.first,
          const SizedBox(height: 8),
          bars.last,
        ],
      );
    }
    return Row(
      children: <Widget>[
        Expanded(child: bars.first),
        const SizedBox(width: 10),
        Expanded(child: bars.last),
      ],
    );
  }
}

class ScoreDetailsCard extends StatelessWidget {
  const ScoreDetailsCard({required this.result, super.key});

  final ScoreResult result;

  @override
  Widget build(BuildContext context) {
    if (!result.isAvailable) {
      return Container(
        padding: const EdgeInsets.all(22),
        decoration: _cardDecoration,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Icon(Icons.work_outline_rounded, color: AppColors.cobalt),
            const SizedBox(height: 14),
            Text(result.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 7),
            Text(result.subtitle,
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 14),
            const Text(
              'Your quality score does not change. Job Match is calculated only against text you choose to paste.',
              style:
                  TextStyle(color: AppColors.slate, fontSize: 12, height: 1.45),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 54,
                height: 54,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.cobalt,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${result.overall}',
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      result.title,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      result.subtitle,
                      style:
                          const TextStyle(color: AppColors.slate, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          for (final ScoreMetric metric in result.metrics) ...<Widget>[
            _MetricRow(metric: metric),
            const SizedBox(height: 16),
          ],
          const Divider(color: AppColors.border),
          const SizedBox(height: 12),
          const Text(
            'Recommended next steps',
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          for (final ScoreSuggestion suggestion in result.suggestions.take(2))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Padding(
                    padding: EdgeInsets.only(top: 3),
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      size: 14,
                      color: AppColors.cobalt,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          suggestion.title,
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          suggestion.explanation,
                          style: const TextStyle(
                            color: AppColors.slate,
                            fontSize: 11,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const Text(
            'These scores guide improvement; they do not guarantee an interview.',
            style: TextStyle(color: AppColors.slate, fontSize: 10),
          ),
        ],
      ),
    );
  }

  static final BoxDecoration _cardDecoration = BoxDecoration(
    color: AppColors.paper,
    borderRadius: BorderRadius.circular(10),
    border: Border.all(color: AppColors.border),
    boxShadow: const <BoxShadow>[
      BoxShadow(
        color: Color(0x120F1B2D),
        blurRadius: 30,
        offset: Offset(0, 12),
      ),
    ],
  );
}

class TruthLockBanner extends StatelessWidget {
  const TruthLockBanner({this.dark = false, super.key});

  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1C2C47) : const Color(0xFFEAF7F0),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: dark ? const Color(0xFF385278) : const Color(0xFFB9E0C9),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(Icons.verified_user_outlined, color: AppColors.success),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Truth Lock is on',
                  style: TextStyle(
                    color: dark ? AppColors.white : AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'New facts, numbers and skills stay pending until you confirm them. AI can reword evidence, never invent it.',
                  style: TextStyle(
                    color: dark ? const Color(0xFFB9C2D0) : AppColors.slate,
                    fontSize: 11,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class TopFixesPanel extends StatelessWidget {
  const TopFixesPanel(
      {required this.suggestions, this.dark = false, super.key});

  final List<ScoreSuggestion> suggestions;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final List<ScoreSuggestion> fixes = suggestions
        .where((ScoreSuggestion item) => item.estimatedGain > 0)
        .take(3)
        .toList();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF16243A) : AppColors.paper,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: dark ? const Color(0xFF2D405F) : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Top ${fixes.length} fixes',
            style: TextStyle(
              color: dark ? AppColors.white : AppColors.ink,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Ranked by estimated score gain. You review every change.',
            style: TextStyle(
              color: dark ? const Color(0xFFB9C2D0) : AppColors.slate,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 14),
          if (fixes.isEmpty)
            Text(
              'Add or edit your CV to generate specific fixes.',
              style: TextStyle(
                color: dark ? const Color(0xFFB9C2D0) : AppColors.slate,
                fontSize: 12,
              ),
            )
          else
            for (int index = 0; index < fixes.length; index++)
              _FixRow(
                index: index + 1,
                suggestion: fixes[index],
                dark: dark,
              ),
        ],
      ),
    );
  }
}

class _FixRow extends StatelessWidget {
  const _FixRow({
    required this.index,
    required this.suggestion,
    required this.dark,
  });

  final int index;
  final ScoreSuggestion suggestion;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 25,
            height: 25,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.cobalt,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              '$index',
              style: const TextStyle(
                color: AppColors.white,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  suggestion.title,
                  style: TextStyle(
                    color: dark ? AppColors.white : AppColors.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: <Widget>[
                    _Tag(
                        label: '+${suggestion.estimatedGain} potential',
                        dark: dark),
                    if (suggestion.needsEvidence)
                      _Tag(label: 'Evidence required', dark: dark),
                  ],
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => _showReview(context),
            child: const Text('Review'),
          ),
        ],
      ),
    );
  }

  Future<void> _showReview(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Review before applying'),
        content: Text(
          '${suggestion.explanation}\n\nThis prototype never changes your CV silently. The production flow will show a version diff and ask you to approve it.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Keep unchanged'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Understood'),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.dark});

  final String label;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF253A58) : AppColors.selected,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: dark ? const Color(0xFFC9D7FF) : AppColors.cobalt,
          fontSize: 9,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({required this.metric});

  final ScoreMetric metric;

  @override
  Widget build(BuildContext context) {
    final Color color = metric.value >= 80
        ? AppColors.success
        : metric.value >= 65
            ? AppColors.cobalt
            : AppColors.warning;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                '${metric.label} · ${metric.weight}%',
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              '${metric.value}',
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            minHeight: 6,
            value: metric.value / 100,
            backgroundColor: const Color(0xFFE9E5DC),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          metric.explanation,
          style: const TextStyle(color: AppColors.slate, fontSize: 10),
        ),
      ],
    );
  }
}
