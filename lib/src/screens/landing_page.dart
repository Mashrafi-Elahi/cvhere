import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app_theme.dart';
import '../widgets/brand_shell.dart';

class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage> {
  final GlobalKey _howItWorksKey = GlobalKey();

  Future<void> _scrollToHowItWorks() async {
    final BuildContext? target = _howItWorksKey.currentContext;
    if (target == null) return;
    await Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      alignment: 0.08,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: BrandHeader(onHowItWorks: _scrollToHowItWorks),
          ),
          const SliverToBoxAdapter(child: _Hero()),
          const SliverToBoxAdapter(child: _TrustStrip()),
          SliverToBoxAdapter(
            child: _LandingSection(
              key: _howItWorksKey,
              eyebrow: 'HOST YOUR CV IN MINUTES',
              title: 'One PDF. One memorable link.',
              body:
                  'Keep the résumé you already polished. CVHere validates it, '
                  'shows the exact file, and gives recruiters a clean place to '
                  'view it.',
              child: const _HowItWorks(),
            ),
          ),
          const SliverToBoxAdapter(child: _PublicLinkSection()),
          const SliverToBoxAdapter(
            child: _LandingSection(
              eyebrow: 'RECRUITER VIEW',
              title: 'The document gets the stage.',
              body:
                  'No edit controls, account menus or template noise. Just your '
                  'name, an accurate PDF viewer and useful document actions.',
              child: _RecruiterPreview(),
            ),
          ),
          const SliverToBoxAdapter(child: _InsightsSection()),
          const SliverToBoxAdapter(child: _PrivacySection()),
          const SliverToBoxAdapter(
            child: _LandingSection(
              eyebrow: 'EARLY FEEDBACK',
              title: 'Built for the handoff that matters.',
              body: 'Replaceable sample feedback from fictional launch users.',
              child: _Feedback(),
            ),
          ),
          const SliverToBoxAdapter(
            child: _LandingSection(
              eyebrow: 'FAQ',
              title: 'Straight answers.',
              body: '',
              child: _Faq(),
            ),
          ),
          const SliverToBoxAdapter(child: _FinalCta()),
          const SliverToBoxAdapter(child: DarkFooter()),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final bool narrow = MediaQuery.sizeOf(context).width < 840;
    final Widget copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Text(
          'YOUR CV.\nONE CLEAN LINK.',
          style: TextStyle(
            color: AppColors.cobalt,
            fontSize: 12,
            letterSpacing: 2.2,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'Stop sending\nattachments.',
          style: Theme.of(context).textTheme.displayLarge?.copyWith(
                fontSize: narrow ? 52 : 76,
              ),
        ),
        const SizedBox(height: 24),
        Text(
          'Upload the PDF you already trust. Claim a memorable CVHere URL '
          'and share a recruiter-ready view in minutes.',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 30),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: <Widget>[
            FilledButton.icon(
              key: const Key('hero-host-my-cv'),
              onPressed: () => context.go('/host'),
              icon: const Icon(Icons.upload_file),
              label: const Text('Host my CV'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 18,
                ),
              ),
            ),
            OutlinedButton.icon(
              key: const Key('hero-view-demo'),
              onPressed: () => context.go('/u/demo'),
              icon: const Icon(Icons.open_in_new),
              label: const Text('View demo'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 18,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        const Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.lock_outline, size: 17, color: AppColors.success),
            SizedBox(width: 7),
            Flexible(
              child: Text(
                'Private until you press Publish · No credit card',
                style: TextStyle(color: AppColors.slate, fontSize: 12),
              ),
            ),
          ],
        ),
      ],
    );
    const Widget mock = _StableProductMock();
    return ColoredBox(
      color: AppColors.paper,
      child: PageWidth(
        padding: EdgeInsets.symmetric(
          horizontal: narrow ? 18 : 32,
          vertical: narrow ? 56 : 88,
        ),
        child: narrow
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  copy,
                  const SizedBox(height: 46),
                  mock,
                ],
              )
            : Row(
                children: <Widget>[
                  Expanded(flex: 9, child: copy),
                  const SizedBox(width: 56),
                  const Expanded(flex: 10, child: mock),
                ],
              ),
      ),
    );
  }
}

class _StableProductMock extends StatelessWidget {
  const _StableProductMock();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 490,
      decoration: BoxDecoration(
        color: const Color(0xFF0D1C35),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x250B1730),
            blurRadius: 42,
            offset: Offset(0, 22),
          ),
        ],
      ),
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Row(
              children: <Widget>[
                ...<Color>[
                  const Color(0xFFFF6B6B),
                  const Color(0xFFF6C65B),
                  const Color(0xFF42C795),
                ].map(
                  (Color color) => Container(
                    width: 9,
                    height: 9,
                    margin: const EdgeInsets.only(right: 7),
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'cvhere.me/u/ayesha-rahman',
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFFAEBBD0),
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 4, 22, 22),
              child: Stack(
                children: <Widget>[
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFE),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(44, 42, 44, 32),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Text(
                              'AYESHA RAHMAN',
                              style: TextStyle(
                                color: AppColors.ink,
                                fontFamily: 'Georgia',
                                fontSize: 24,
                              ),
                            ),
                            const SizedBox(height: 7),
                            const Text(
                              'SOFTWARE ENGINEER',
                              style: TextStyle(
                                color: AppColors.cobalt,
                                fontSize: 9,
                                letterSpacing: 1.4,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 24),
                            _mockLine(1),
                            _mockLine(.83),
                            _mockLine(.92),
                            const SizedBox(height: 24),
                            const Text(
                              'EXPERIENCE',
                              style: TextStyle(
                                color: AppColors.ink,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _mockLine(.72),
                            _mockLine(.98),
                            _mockLine(.88),
                            _mockLine(.94),
                            const Spacer(),
                            LayoutBuilder(
                              builder: (
                                BuildContext context,
                                BoxConstraints constraints,
                              ) {
                                return Row(
                                  children: <Widget>[
                                    const Icon(
                                      Icons.visibility_outlined,
                                      size: 16,
                                      color: AppColors.cobalt,
                                    ),
                                    const SizedBox(width: 7),
                                    const Expanded(
                                      child: Text(
                                        'Recruiter-ready view',
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: AppColors.cobalt,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                    if (constraints.maxWidth >=
                                        250) ...<Widget>[
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEAF0FF),
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: const Text(
                                          'PUBLISHED',
                                          style: TextStyle(
                                            color: AppColors.cobalt,
                                            fontSize: 8,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 185,
                    child: Container(
                      height: 2,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: <Color>[
                            Colors.transparent,
                            Color(0xFF2F73FF),
                            Colors.transparent,
                          ],
                        ),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: Color(0xAA2F73FF),
                            blurRadius: 14,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _mockLine(double factor) {
    return FractionallySizedBox(
      widthFactor: factor,
      child: Container(
        height: 6,
        margin: const EdgeInsets.only(bottom: 9),
        decoration: BoxDecoration(
          color: const Color(0xFFD9E0EA),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }
}

class _TrustStrip extends StatelessWidget {
  const _TrustStrip();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.ink,
      child: PageWidth(
        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 18),
        child: Wrap(
          alignment: WrapAlignment.spaceAround,
          runSpacing: 14,
          spacing: 22,
          children: <Widget>[
            _TrustItem(Icons.picture_as_pdf_outlined, 'Your real PDF'),
            _TrustItem(Icons.lock_outline, 'Private by default'),
            _TrustItem(Icons.link, 'Unique public URL'),
            _TrustItem(Icons.restart_alt, 'Replace or unpublish'),
          ],
        ),
      ),
    );
  }
}

class _TrustItem extends StatelessWidget {
  const _TrustItem(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 18, color: const Color(0xFF7FA7FF)),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _LandingSection extends StatelessWidget {
  const _LandingSection({
    required this.eyebrow,
    required this.title,
    required this.body,
    required this.child,
    super.key,
  });

  final String eyebrow;
  final String title;
  final String body;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PageWidth(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 82),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            eyebrow,
            style: const TextStyle(
              color: AppColors.cobalt,
              fontSize: 11,
              letterSpacing: 1.8,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          Text(title, style: Theme.of(context).textTheme.headlineLarge),
          if (body.isNotEmpty) ...<Widget>[
            const SizedBox(height: 16),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 690),
              child: Text(body, style: Theme.of(context).textTheme.bodyLarge),
            ),
          ],
          const SizedBox(height: 46),
          child,
        ],
      ),
    );
  }
}

class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool stack = constraints.maxWidth < 720;
        const List<Widget> steps = <Widget>[
          _Step('01', 'Claim', 'Choose a unique, lowercase CVHere username.'),
          _Step('02', 'Validate',
              'Upload one PDF and watch each real check run.'),
          _Step(
              '03', 'Publish', 'Review the exact file, then share your link.'),
        ];
        return stack
            ? Column(
                children: steps
                    .map(
                      (Widget step) => Padding(
                        padding: const EdgeInsets.only(bottom: 30),
                        child: step,
                      ),
                    )
                    .toList(),
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children:
                    steps.map((Widget step) => Expanded(child: step)).toList(),
              );
      },
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.number, this.title, this.body);

  final String number;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            number,
            style: const TextStyle(
              color: AppColors.cobalt,
              fontFamily: 'Georgia',
              fontSize: 42,
            ),
          ),
          const SizedBox(height: 15),
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(body),
        ],
      ),
    );
  }
}

class _PublicLinkSection extends StatelessWidget {
  const _PublicLinkSection();

  @override
  Widget build(BuildContext context) {
    final bool narrow = MediaQuery.sizeOf(context).width < 760;
    return ColoredBox(
      color: AppColors.softBlue,
      child: PageWidth(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 72),
        child: Flex(
          direction: narrow ? Axis.vertical : Axis.horizontal,
          crossAxisAlignment:
              narrow ? CrossAxisAlignment.start : CrossAxisAlignment.center,
          children: <Widget>[
            Expanded(
              flex: narrow ? 0 : 6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'YOUR PUBLIC LINK',
                    style: TextStyle(
                      color: AppColors.cobalt,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.6,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Easy to say.\nEasy to remember.',
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'The guaranteed version 1.1 link works as a normal path. '
                    'Custom subdomains are prepared, but only become active '
                    'after wildcard DNS is configured and tested.',
                  ),
                ],
              ),
            ),
            SizedBox(width: narrow ? 0 : 54, height: narrow ? 38 : 0),
            Expanded(
              flex: narrow ? 0 : 5,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.paper,
                  border: Border.all(color: const Color(0xFFB7C8F2)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'cvhere.me/u/',
                      style: TextStyle(color: AppColors.slate, fontSize: 18),
                    ),
                    const Text(
                      'ayesha-rahman',
                      style: TextStyle(
                        color: AppColors.cobalt,
                        fontFamily: 'Georgia',
                        fontSize: 28,
                      ),
                    ),
                    const SizedBox(height: 22),
                    FilledButton(
                      onPressed: () => context.go('/signup'),
                      child: const Text('Claim yours first'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecruiterPreview extends StatelessWidget {
  const _RecruiterPreview();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(14),
        color: AppColors.white,
      ),
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: <Widget>[
                const CircleAvatar(
                  backgroundColor: AppColors.selected,
                  child: Icon(Icons.person_outline, color: AppColors.cobalt),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Ayesha Rahman',
                        style: TextStyle(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text('Software Engineer · Updated today'),
                    ],
                  ),
                ),
                if (MediaQuery.sizeOf(context).width > 520)
                  const Wrap(
                    spacing: 8,
                    children: <Widget>[
                      Chip(label: Text('Download')),
                      Chip(label: Text('Print')),
                      Chip(label: Text('Share')),
                    ],
                  ),
              ],
            ),
          ),
          Container(
            height: 280,
            margin: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            color: const Color(0xFFEEF1F6),
            alignment: Alignment.center,
            child: Container(
              width: 190,
              height: 245,
              padding: const EdgeInsets.all(22),
              color: Colors.white,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'AYESHA RAHMAN',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 18),
                  ...List<Widget>.generate(
                    8,
                    (int index) => Container(
                      width: index % 3 == 0 ? 105 : double.infinity,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 8),
                      color: const Color(0xFFD6DDE8),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrivacySection extends StatelessWidget {
  const _PrivacySection();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.ink,
      child: PageWidth(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 78),
        child: Wrap(
          spacing: 58,
          runSpacing: 42,
          children: <Widget>[
            SizedBox(
              width: 480,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'YOU STAY IN CONTROL',
                    style: TextStyle(
                      color: Color(0xFF7FA7FF),
                      fontSize: 11,
                      letterSpacing: 1.7,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Private until\nyou publish.',
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                          color: Colors.white,
                        ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Your PDF lives in private storage. Unpublishing stops new '
                    'public resolutions. Replace or delete the file from your '
                    'owner dashboard.',
                    style: TextStyle(
                      color: Color(0xFFB9C2D0),
                      fontSize: 17,
                      height: 1.55,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(
              width: 480,
              child: Column(
                children: <Widget>[
                  _ControlRow(
                      Icons.visibility_outlined, 'Preview before publish'),
                  _ControlRow(
                      Icons.swap_horiz, 'Replace without changing the link'),
                  _ControlRow(
                      Icons.visibility_off_outlined, 'Unpublish at any time'),
                  _ControlRow(
                      Icons.analytics_outlined, 'Owner-only view insights'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ControlRow extends StatelessWidget {
  const _ControlRow(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: <Widget>[
          Icon(icon, color: const Color(0xFF7FA7FF)),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightsSection extends StatelessWidget {
  const _InsightsSection();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.softBlue,
      child: PageWidth(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 82),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool stacked = constraints.maxWidth < 820;
            final Widget copy = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'CV VIEW INSIGHTS',
                  style: TextStyle(
                    color: AppColors.cobalt,
                    fontSize: 11,
                    letterSpacing: 1.8,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'See who viewed\nyour profile.',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 18),
                const Text(
                  'See owner-only view activity, approximate countries, '
                  'sources, devices and job-specific tracked-link performance. '
                  'You see useful activity—not an anonymous visitor’s name.',
                  style: TextStyle(fontSize: 17, height: 1.55),
                ),
                const SizedBox(height: 22),
                const Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: <Widget>[
                    _InsightPill('Owner-only'),
                    _InsightPill('Bot filtered'),
                    _InsightPill('No raw IP storage'),
                  ],
                ),
              ],
            );
            const Widget dashboard = _InsightsMock();

            if (stacked) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  copy,
                  const SizedBox(height: 42),
                  dashboard,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                Expanded(flex: 5, child: copy),
                const SizedBox(width: 54),
                const Expanded(flex: 7, child: dashboard),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _InsightPill extends StatelessWidget {
  const _InsightPill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFB7C8F2)),
        borderRadius: BorderRadius.circular(40),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.ink,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _InsightsMock extends StatelessWidget {
  const _InsightsMock();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('landing-insights-preview'),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFB7C8F2)),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x160B1730),
            blurRadius: 30,
            offset: Offset(0, 16),
          ),
        ],
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'CV View Insights',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
              Text(
                'Illustrative · 7 days',
                style: TextStyle(color: AppColors.slate, fontSize: 10),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              _InsightMetric('18', 'Total views'),
              _InsightMetric('11', 'Unique visitors'),
              _InsightMetric('3', 'Views today'),
              _InsightMetric('12m', 'Last viewed'),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'RECENT VIEW ACTIVITY',
            style: TextStyle(
              color: AppColors.slate,
              fontSize: 10,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          const _InsightActivity(
            country: 'United States',
            source: 'LinkedIn',
            device: 'Desktop',
            time: '12m ago',
          ),
          const Divider(height: 1),
          const _InsightActivity(
            country: 'Bangladesh',
            source: 'Tracked link',
            device: 'Mobile',
            time: '2h ago',
          ),
          const Divider(height: 1),
          const _InsightActivity(
            country: 'Unknown',
            source: 'Direct / Unknown',
            device: 'Tablet',
            time: 'Yesterday',
          ),
        ],
      ),
    );
  }
}

class _InsightMetric extends StatelessWidget {
  const _InsightMetric(this.value, this.label);

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 118,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F8FC),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            value,
            style: const TextStyle(
              color: AppColors.cobalt,
              fontFamily: 'Georgia',
              fontSize: 22,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(color: AppColors.slate, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _InsightActivity extends StatelessWidget {
  const _InsightActivity({
    required this.country,
    required this.source,
    required this.device,
    required this.time,
  });

  final String country;
  final String source;
  final String device;
  final String time;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.visibility_outlined,
            color: AppColors.cobalt,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$country · $source · $device',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            time,
            style: const TextStyle(color: AppColors.slate, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback();

  @override
  Widget build(BuildContext context) {
    return const Wrap(
      spacing: 24,
      runSpacing: 24,
      children: <Widget>[
        _Quote(
          '“The link felt more deliberate than another attachment in a long email thread.”',
          'Samira K. · Product designer',
        ),
        _Quote(
          '“I replaced my PDF after a typo and did not have to resend a new URL.”',
          'Rafi N. · Graduate engineer',
        ),
        _Quote(
          '“The recruiter view stays out of the way. That is exactly what I wanted.”',
          'Tania M. · Data analyst',
        ),
      ],
    );
  }
}

class _Quote extends StatelessWidget {
  const _Quote(this.quote, this.person);

  final String quote;
  final String person;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 340,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(left: BorderSide(color: AppColors.cobalt, width: 3)),
        ),
        child: Padding(
          padding: const EdgeInsets.only(left: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                quote,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontFamily: 'Georgia',
                  fontSize: 20,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              Text(person, style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Faq extends StatelessWidget {
  const _Faq();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: <Widget>[
        _FaqItem(
          'Does CVHere rebuild or redesign my résumé?',
          'No. Version 1.1 hosts the PDF you upload and displays that exact file.',
        ),
        _FaqItem(
          'What files can I upload?',
          'Version 1.1 accepts one unencrypted PDF that parses and renders successfully. Exact upload limits appear inside the signed-in host flow.',
        ),
        _FaqItem(
          'Can I stop sharing?',
          'Yes. Unpublish to stop new public access, or delete the hosted PDF.',
        ),
        _FaqItem(
          'Can visitors see my analytics?',
          'No. CV View Insights and tracked-link labels are owner-only. Insights describe anonymous activity and never invent a visitor identity.',
        ),
        _FaqItem(
          'Do custom subdomains work immediately?',
          'The guaranteed link is cvhere.me/u/username. A username subdomain requires separate wildcard DNS and hosting setup.',
        ),
      ],
    );
  }
}

class _FaqItem extends StatelessWidget {
  const _FaqItem(this.question, this.answer);

  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 18),
      title: Text(
        question,
        style: const TextStyle(
          color: AppColors.ink,
          fontWeight: FontWeight.w700,
        ),
      ),
      children: <Widget>[
        Align(
          alignment: Alignment.centerLeft,
          child: Text(answer),
        ),
      ],
    );
  }
}

class _FinalCta extends StatelessWidget {
  const _FinalCta();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.cobalt,
      child: PageWidth(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 74),
        child: Center(
          child: Column(
            children: <Widget>[
              const Text(
                'Claim your unique URL\nbefore someone else does.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontFamily: 'Georgia',
                  fontSize: 40,
                  height: 1.12,
                ),
              ),
              const SizedBox(height: 16),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: const Text(
                  'Publish your CV, share one clean link, and use owner-only '
                  'CV View Insights to see when and how it gets viewed.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFFE8EEFF),
                    fontSize: 16,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              FilledButton(
                key: const Key('landing-start-free'),
                onPressed: () => context.go('/signup'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.cobalt,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 18,
                  ),
                ),
                child: const Text('Start free'),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => context.go('/u/demo'),
                child: const Text(
                  'See the recruiter view first',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
