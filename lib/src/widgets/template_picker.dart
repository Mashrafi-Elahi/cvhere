import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../models/resume_template.dart';

class TemplatePicker extends StatelessWidget {
  const TemplatePicker({
    required this.templates,
    required this.selectedId,
    required this.onSelected,
    super.key,
  });

  final List<ResumeTemplate> templates;
  final ResumeTemplateId selectedId;
  final ValueChanged<ResumeTemplateId> onSelected;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool stacked = constraints.maxWidth < 760;
        final List<Widget> cards = templates
            .map(
              (ResumeTemplate template) => _TemplateChoice(
                template: template,
                selected: template.id == selectedId,
                onSelected: () => onSelected(template.id),
              ),
            )
            .toList();
        if (stacked) {
          final double cardWidth =
              constraints.maxWidth < 304 ? 280 : constraints.maxWidth - 24;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: cards
                  .map(
                    (Widget card) => SizedBox(
                      width: cardWidth,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 16),
                        child: card,
                      ),
                    ),
                  )
                  .toList(),
            ),
          );
        }
        return Row(
          children: cards
              .map(
                (Widget card) => Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: card,
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _TemplateChoice extends StatelessWidget {
  const _TemplateChoice({
    required this.template,
    required this.selected,
    required this.onSelected,
  });

  final ResumeTemplate template;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final Color accent = _colorFromHex(template.accentHex);
    return Semantics(
      button: true,
      selected: selected,
      label: 'Use ${template.name} template',
      child: Material(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onSelected,
          borderRadius: BorderRadius.circular(8),
          child: Ink(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: selected ? accent : AppColors.border,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                AspectRatio(
                  aspectRatio: 0.82,
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: _TemplateThumbnail(
                      template: template,
                      accent: accent,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            template.name,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            template.description,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    if (selected)
                      Icon(Icons.check_circle,
                          color: accent, semanticLabel: 'Selected'),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TemplateThumbnail extends StatelessWidget {
  const _TemplateThumbnail({required this.template, required this.accent});

  final ResumeTemplate template;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final bool educationFirst =
        template.sectionOrder.indexOf(ResumeSection.education) <
            template.sectionOrder.indexOf(ResumeSection.experience);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: template.headerStyle == ResumeHeaderStyle.editorial ? 110 : 92,
          height: template.headerStyle == ResumeHeaderStyle.essential ? 8 : 10,
          color: AppColors.ink,
        ),
        const SizedBox(height: 7),
        Container(width: 64, height: 5, color: accent),
        const SizedBox(height: 13),
        Container(
            height: template.headerStyle == ResumeHeaderStyle.graduate ? 3 : 2,
            color: accent),
        const SizedBox(height: 14),
        for (int index = 0; index < 7; index++) ...<Widget>[
          if (educationFirst && index == 1)
            Container(width: 52, height: 5, color: accent),
          FractionallySizedBox(
            widthFactor: index.isEven ? 0.92 : 0.72,
            child: Container(height: 4, color: const Color(0xFFD6D8DD)),
          ),
          const SizedBox(height: 7),
        ],
      ],
    );
  }
}

Color _colorFromHex(String hex) {
  final String normalized = hex.replaceFirst('#', '');
  return Color(int.parse('FF$normalized', radix: 16));
}
