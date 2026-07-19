import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app_theme.dart';
import '../widgets/brand_shell.dart';

class BlogPage extends StatelessWidget {
  const BlogPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: CustomScrollView(
        slivers: <Widget>[
          SliverToBoxAdapter(child: BrandHeader()),
          SliverToBoxAdapter(child: _BlogHero()),
          SliverToBoxAdapter(child: _ArticleBody()),
          SliverToBoxAdapter(child: DarkFooter()),
        ],
      ),
    );
  }
}

class _BlogHero extends StatelessWidget {
  const _BlogHero();

  @override
  Widget build(BuildContext context) {
    final bool narrow = MediaQuery.sizeOf(context).width < 700;
    return Container(
      key: const Key('founder-blog-hero'),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color(0xFF0D1C35),
            Color(0xFF142B51),
            Color(0xFF09162B),
          ],
        ),
      ),
      child: PageWidth(
        maxWidth: 980,
        padding: EdgeInsets.symmetric(
          horizontal: narrow ? 20 : 34,
          vertical: narrow ? 66 : 96,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'DEVELOPER NOTE · 7 MIN READ',
              style: TextStyle(
                color: Color(0xFF7FA7FF),
                fontSize: 10,
                letterSpacing: 1.7,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Did they even open my CV?',
              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                    color: Colors.white,
                    fontSize: narrow ? 52 : 76,
                  ),
            ),
            const SizedBox(height: 22),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 730),
              child: const Text(
                'Why I built CVHere to replace application silence with one '
                'small, honest signal.',
                style: TextStyle(
                  color: Color(0xFFC5D1E4),
                  fontSize: 21,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 30),
            const Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                CircleAvatar(
                  radius: 18,
                  backgroundColor: Color(0xFF7FA7FF),
                  child: Text(
                    'ME',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Text(
                  'Mashrafi Elahi · CSE student & developer',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'July 20, 2026',
                  style: TextStyle(
                    color: Color(0xFF91A4C2),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ArticleBody extends StatelessWidget {
  const _ArticleBody();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.paper,
      child: PageWidth(
        maxWidth: 820,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 76),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const _Lead(
              'I know the loop: polish the résumé, rename the PDF one more '
              'time, send it, and then stare at an empty inbox. The rejection '
              'is not always the hardest part. The silence is.',
            ),
            const SizedBox(height: 38),
            const _ArticleHeading('Applications disappear into a black box'),
            const _Paragraph(
              'An attachment gives you no useful feedback. Maybe the email was '
              'never opened. Maybe the application portal buried the file. '
              'Maybe someone viewed it and moved on. From the candidate side, '
              'all three outcomes feel exactly the same.',
            ),
            const _Paragraph(
              'That uncertainty changes how people apply. We resend files, '
              'rewrite cover letters without evidence, or assume our work is '
              'bad when it may never have been seen.',
            ),
            const SizedBox(height: 28),
            const _PullQuote(
              'CVHere cannot promise an interview. It can give you a more '
              'honest answer to one question: did the public CV page load?',
            ),
            const SizedBox(height: 42),
            const _ArticleHeading('The signal CVHere can provide'),
            const _Paragraph(
              'CVHere hosts the PDF you already trust at one clean URL. When '
              'that published page successfully loads, CV View Insights can '
              'record an anonymous view event for the owner.',
            ),
            const SizedBox(height: 18),
            const _SignalList(),
            const SizedBox(height: 36),
            const _ArticleHeading('What it deliberately does not claim'),
            const _Paragraph(
              'A view is not proof that a recruiter read every page. It is not '
              'proof of interest, and it is not a promise of a response. Most '
              'public visitors are anonymous, so CVHere must never invent a '
              'name or tell you that a specific person viewed the résumé.',
            ),
            const _Paragraph(
              'Owner views, obvious bots, social preview crawlers and rapid '
              'refreshes should not inflate the number. Approximate country or '
              'source data may also be unknown. Unknown stays unknown.',
            ),
            const SizedBox(height: 36),
            const _ArticleHeading('Why tracked application links matter'),
            const _Paragraph(
              'You can create a private label such as “Acme — Software '
              'Engineer” and share its random tracking link with that '
              'application. The company and job title remain private; the '
              'visitor sees the same clean CV.',
            ),
            const _Paragraph(
              'Over time, that gives you a small comparison between where you '
              'applied and where the CV was actually opened. It is not an '
              'enterprise surveillance dashboard. It is a practical signal '
              'for a job seeker who currently has none.',
            ),
            const SizedBox(height: 36),
            const _ArticleHeading('The product promise'),
            const _Paragraph(
              'Upload one PDF. Keep it private until you publish. Share one '
              'memorable link. Replace the file without changing that link. '
              'Unpublish whenever you want. If the public page is viewed, see '
              'honest anonymous activity in your owner dashboard.',
            ),
            const SizedBox(height: 48),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: AppColors.softBlue,
                border: Border.all(color: const Color(0xFFB7C8F2)),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Your CV already exists. Give it a link—and a signal.',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'The guest demo works without an account. Hosting requires '
                    'the online backend to be configured.',
                  ),
                  const SizedBox(height: 22),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: <Widget>[
                      FilledButton(
                        key: const Key('blog-host-cta'),
                        onPressed: () => context.go('/host'),
                        child: const Text('Host my CV'),
                      ),
                      OutlinedButton(
                        key: const Key('blog-demo-cta'),
                        onPressed: () => context.go('/u/demo'),
                        child: const Text('View guest demo'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Lead extends StatelessWidget {
  const _Lead(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.ink,
        fontFamily: 'Georgia',
        fontSize: 27,
        height: 1.5,
      ),
    );
  }
}

class _ArticleHeading extends StatelessWidget {
  const _ArticleHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Text(
        text,
        style: Theme.of(context).textTheme.headlineMedium,
      ),
    );
  }
}

class _Paragraph extends StatelessWidget {
  const _Paragraph(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.slate,
          fontSize: 17,
          height: 1.72,
        ),
      ),
    );
  }
}

class _PullQuote extends StatelessWidget {
  const _PullQuote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(
          left: BorderSide(color: AppColors.cobalt, width: 4),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 0, 8),
        child: Text(
          text,
          style: const TextStyle(
            color: AppColors.ink,
            fontFamily: 'Georgia',
            fontSize: 25,
            height: 1.5,
          ),
        ),
      ),
    );
  }
}

class _SignalList extends StatelessWidget {
  const _SignalList();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: <Widget>[
        _SignalRow(
          Icons.schedule,
          'When a successful public-page view happened',
        ),
        _SignalRow(
          Icons.public,
          'Approximate country when trusted edge data exists',
        ),
        _SignalRow(
          Icons.call_split,
          'Source classification such as LinkedIn, email or direct',
        ),
        _SignalRow(
          Icons.devices_outlined,
          'Mobile, tablet or desktop category',
        ),
        _SignalRow(
          Icons.link,
          'Performance of private job-specific tracked links',
        ),
      ],
    );
  }
}

class _SignalRow extends StatelessWidget {
  const _SignalRow(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: AppColors.selected,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.cobalt, size: 19),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Text(
                label,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
