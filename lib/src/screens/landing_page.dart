import 'dart:async';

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
          const SliverToBoxAdapter(child: _ChannelTicker()),
          SliverToBoxAdapter(
            child: _LandingSection(
              key: _howItWorksKey,
              eyebrow: 'HOST YOUR CV IN MINUTES',
              title: 'From PDF to useful signal.',
              body:
                  'Keep the résumé you already polished. CVHere validates it, '
                  'publishes one memorable link, and records anonymous view '
                  'activity after the public page loads.',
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
          const SliverToBoxAdapter(child: _WalkthroughSection()),
          const SliverToBoxAdapter(child: _InsightsSection()),
          const SliverToBoxAdapter(child: _PrivacySection()),
          const SliverToBoxAdapter(child: _ReferralSection()),
          const SliverToBoxAdapter(
            child: _LandingSection(
              key: Key('landing-feedback-section'),
              eyebrow: 'FEEDBACK PREVIEW',
              title: 'Built for the handoff that matters.',
              body: 'Illustrative pre-launch feedback—not verified customer '
                  'testimonials.',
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
          SliverToBoxAdapter(
            child: DarkFooter(onHowItWorks: _scrollToHowItWorks),
          ),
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
          'HOST · SHARE · UNDERSTAND',
          style: TextStyle(
            color: AppColors.cobalt,
            fontSize: 12,
            letterSpacing: 2.2,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'One link for\nevery application.',
          style: Theme.of(context).textTheme.displayLarge?.copyWith(
                fontSize: narrow ? 52 : 76,
              ),
        ),
        const SizedBox(height: 18),
        _KineticPromise(narrow: narrow),
        const SizedBox(height: 18),
        Text(
          'Upload the PDF you already trust. Claim a memorable CVHere URL '
          'and learn when that public page gets viewed—without pretending to '
          'know an anonymous visitor’s identity.',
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
              label: const Text('Open live demo'),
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

class _KineticPromise extends StatefulWidget {
  const _KineticPromise({required this.narrow});

  final bool narrow;

  @override
  State<_KineticPromise> createState() => _KineticPromiseState();
}

class _KineticPromiseState extends State<_KineticPromise> {
  static const List<String> _promises = <String>[
    'Know when it gets viewed.',
    'Track each private application link.',
    'Replace the PDF. Keep the URL.',
  ];

  Timer? _typingTimer;
  Timer? _holdTimer;
  int _activeIndex = 0;
  int _visibleCharacters = 0;
  bool? _reduceMotion;

  String get _activePromise => _promises[_activeIndex];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool nextReduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion == nextReduceMotion) return;
    _reduceMotion = nextReduceMotion;
    _typingTimer?.cancel();
    _holdTimer?.cancel();
    if (nextReduceMotion) {
      _activeIndex = 0;
      _visibleCharacters = _promises.first.length;
    } else {
      _activeIndex = 0;
      _visibleCharacters = 0;
      _startTyping();
    }
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    _holdTimer?.cancel();
    super.dispose();
  }

  void _startTyping() {
    _typingTimer?.cancel();
    _typingTimer = Timer.periodic(const Duration(milliseconds: 42), (
      Timer timer,
    ) {
      if (!mounted) return;
      if (_visibleCharacters >= _activePromise.length) {
        timer.cancel();
        _holdTimer = Timer(const Duration(milliseconds: 1850), _showNext);
        return;
      }
      setState(() => _visibleCharacters += 1);
    });
  }

  void _showNext() {
    if (!mounted || (_reduceMotion ?? false)) return;
    setState(() {
      _activeIndex = (_activeIndex + 1) % _promises.length;
      _visibleCharacters = 0;
    });
    _startTyping();
  }

  @override
  Widget build(BuildContext context) {
    final String visible = _activePromise.substring(
      0,
      _visibleCharacters.clamp(0, _activePromise.length),
    );
    return Semantics(
      key: const Key('hero-kinetic-promise'),
      label: _activePromise,
      liveRegion: true,
      child: SizedBox(
        height: widget.narrow ? 76 : 54,
        child: Align(
          alignment: Alignment.centerLeft,
          child: AnimatedSwitcher(
            duration: (_reduceMotion ?? false)
                ? Duration.zero
                : const Duration(milliseconds: 360),
            transitionBuilder: (Widget child, Animation<double> animation) {
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, .28),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    ),
                  ),
                  child: child,
                ),
              );
            },
            child: ExcludeSemantics(
              key: ValueKey<int>(_activeIndex),
              child: Text.rich(
                TextSpan(
                  children: <InlineSpan>[
                    TextSpan(text: visible),
                    if (!(_reduceMotion ?? false))
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Container(
                          key: const Key('hero-typing-cursor'),
                          width: 2,
                          height: widget.narrow ? 22 : 27,
                          margin: const EdgeInsets.only(left: 3),
                          color: AppColors.cobalt,
                        ),
                      ),
                  ],
                ),
                style: TextStyle(
                  color: AppColors.cobalt,
                  fontSize: widget.narrow ? 23 : 28,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.55,
                ),
              ),
            ),
          ),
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
                  const Positioned.fill(child: _AnimatedScanLine()),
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

class _AnimatedScanLine extends StatefulWidget {
  const _AnimatedScanLine();

  @override
  State<_AnimatedScanLine> createState() => _AnimatedScanLineState();
}

class _AnimatedScanLineState extends State<_AnimatedScanLine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );
  bool? _reduceMotion;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool nextReduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion == nextReduceMotion) return;
    _reduceMotion = nextReduceMotion;
    if (nextReduceMotion) {
      _controller
        ..stop()
        ..value = .48;
    } else {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? child) {
          return Align(
            key: const Key('landing-scan-line'),
            alignment: Alignment(0, -0.82 + (_controller.value * 1.64)),
            child: child,
          );
        },
        child: Container(
          height: 2,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: <Color>[
                Colors.transparent,
                Color(0xFF2F73FF),
                Color(0xFF67D7FF),
                Color(0xFF2F73FF),
                Colors.transparent,
              ],
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Color(0xAA2F73FF),
                blurRadius: 18,
                spreadRadius: 3,
              ),
            ],
          ),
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

class _ChannelTicker extends StatefulWidget {
  const _ChannelTicker();

  @override
  State<_ChannelTicker> createState() => _ChannelTickerState();
}

class _ChannelTickerState extends State<_ChannelTicker>
    with SingleTickerProviderStateMixin {
  static const List<(IconData, String)> _channels = <(IconData, String)>[
    (Icons.work_outline, 'LinkedIn'),
    (Icons.mail_outline, 'Email'),
    (Icons.language, 'Job portals'),
    (Icons.chat_outlined, 'WhatsApp'),
    (Icons.link, 'Tracked links'),
    (Icons.send_outlined, 'Direct sharing'),
  ];

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 18),
  );
  bool? _reduceMotion;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool nextReduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion == nextReduceMotion) return;
    _reduceMotion = nextReduceMotion;
    if (nextReduceMotion) {
      _controller
        ..stop()
        ..value = 0;
    } else {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.paper,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 24),
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: AppColors.border),
          ),
        ),
        child: Column(
          children: <Widget>[
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 18),
              child: Text(
                'SHARE IT WHERE APPLICATIONS ALREADY HAPPEN',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.slate,
                  fontSize: 10,
                  letterSpacing: 1.6,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final double itemWidth = constraints.maxWidth < 600 ? 154 : 188;
                final double trackWidth = itemWidth * _channels.length;
                final List<(IconData, String)> repeated = <(IconData, String)>[
                  ..._channels,
                  ..._channels,
                ];
                return ClipRect(
                  child: SizedBox(
                    key: const Key('landing-channel-ticker'),
                    height: 48,
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (BuildContext context, Widget? child) {
                        return Transform.translate(
                          key: const Key('landing-channel-track'),
                          offset: Offset(
                            -trackWidth * _controller.value,
                            0,
                          ),
                          child: child,
                        );
                      },
                      child: OverflowBox(
                        alignment: Alignment.centerLeft,
                        minWidth: trackWidth * 2,
                        maxWidth: trackWidth * 2,
                        child: Row(
                          children: repeated
                              .map(
                                ((IconData, String) channel) => SizedBox(
                                  width: itemWidth,
                                  child: _ChannelItem(
                                    icon: channel.$1,
                                    label: channel.$2,
                                  ),
                                ),
                              )
                              .toList(growable: false),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ChannelItem extends StatelessWidget {
  const _ChannelItem({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.white,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(40),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(icon, color: AppColors.cobalt, size: 18),
              const SizedBox(width: 9),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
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
        final bool stack = constraints.maxWidth < 780;
        const List<_StepData> steps = <_StepData>[
          _StepData(
            Icons.alternate_email,
            '01',
            'Claim',
            'Choose a unique, lowercase CVHere username.',
          ),
          _StepData(
            Icons.picture_as_pdf_outlined,
            '02',
            'Validate',
            'Upload one PDF and watch each real check run.',
          ),
          _StepData(
            Icons.public,
            '03',
            'Publish',
            'Review the exact file, then share one clean link.',
          ),
          _StepData(
            Icons.insights_outlined,
            '04',
            'Understand',
            'See anonymous views, sources and tracked-link performance.',
          ),
        ];
        if (stack) {
          return Column(
            children: List<Widget>.generate(
              steps.length,
              (int index) => _Step(
                data: steps[index],
                compact: true,
                last: index == steps.length - 1,
              ),
            ),
          );
        }
        return Stack(
          children: <Widget>[
            const Positioned(
              left: 74,
              right: 74,
              top: 37,
              child: Divider(
                height: 1,
                color: Color(0xFFB7C8F2),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: steps
                  .map(
                    (_StepData step) => Expanded(
                      child: _Step(data: step),
                    ),
                  )
                  .toList(growable: false),
            ),
          ],
        );
      },
    );
  }
}

class _StepData {
  const _StepData(
    this.icon,
    this.number,
    this.title,
    this.body,
  );

  final IconData icon;
  final String number;
  final String title;
  final String body;
}

class _Step extends StatelessWidget {
  const _Step({
    required this.data,
    this.compact = false,
    this.last = false,
  });

  final _StepData data;
  final bool compact;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final Widget marker = Container(
      width: 74,
      height: 74,
      decoration: BoxDecoration(
        color: data.number == '04' ? AppColors.cobalt : AppColors.paper,
        shape: BoxShape.circle,
        border: Border.all(
          color:
              data.number == '04' ? AppColors.cobalt : const Color(0xFFB7C8F2),
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x120B1730),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Icon(
        data.icon,
        color: data.number == '04' ? Colors.white : AppColors.cobalt,
        size: 26,
      ),
    );
    final Widget copy = Column(
      crossAxisAlignment:
          compact ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: <Widget>[
        Text(
          '${data.number}. ${data.title}',
          textAlign: compact ? TextAlign.left : TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Text(
          data.body,
          textAlign: compact ? TextAlign.left : TextAlign.center,
        ),
      ],
    );

    if (compact) {
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Column(
              children: <Widget>[
                marker,
                if (!last)
                  const Expanded(
                    child: VerticalDivider(
                      color: Color(0xFFB7C8F2),
                      width: 1,
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: 10, bottom: last ? 0 : 34),
                child: copy,
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        children: <Widget>[
          marker,
          const SizedBox(height: 22),
          copy,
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

class _WalkthroughSection extends StatelessWidget {
  const _WalkthroughSection();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.paper,
      child: PageWidth(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 86),
        child: Column(
          key: const Key('landing-walkthrough-section'),
          children: <Widget>[
            const Text(
              'SEE THE HANDOFF',
              style: TextStyle(
                color: AppColors.cobalt,
                fontSize: 11,
                letterSpacing: 1.8,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Watch the whole idea click.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 14),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 690),
              child: const Text(
                'A short video walkthrough is coming. The working guest demo '
                'is ready now, from recruiter view to document actions.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17, height: 1.55),
              ),
            ),
            const SizedBox(height: 38),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    Color(0xFF0D1C35),
                    Color(0xFF111F3E),
                    Color(0xFF0A1730),
                  ],
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x260B1730),
                    blurRadius: 38,
                    offset: Offset(0, 20),
                  ),
                ],
              ),
              child: Column(
                children: <Widget>[
                  Row(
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
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'CVHERE PRODUCT WALKTHROUGH',
                          maxLines: 2,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            color: Color(0xFF91A4C2),
                            fontSize: 9,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 34),
                  const _WalkthroughFlow(),
                  const SizedBox(height: 34),
                  FilledButton.icon(
                    key: const Key('landing-walkthrough-demo'),
                    onPressed: () => context.go('/u/demo'),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.cobalt,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 17,
                      ),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Open the live demo'),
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

class _WalkthroughFlow extends StatelessWidget {
  const _WalkthroughFlow();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool stacked = constraints.maxWidth < 720;
        const List<_WalkthroughStageData> stages = <_WalkthroughStageData>[
          _WalkthroughStageData(
            Icons.picture_as_pdf_outlined,
            'PDF VALIDATED',
            'The exact file is ready.',
          ),
          _WalkthroughStageData(
            Icons.link,
            'LINK PUBLISHED',
            'One URL goes everywhere.',
          ),
          _WalkthroughStageData(
            Icons.visibility_outlined,
            'VIEW RECORDED',
            'Anonymous activity reaches the owner.',
          ),
        ];
        if (stacked) {
          return Column(
            children: List<Widget>.generate(
              stages.length,
              (int index) => Column(
                children: <Widget>[
                  _WalkthroughStage(data: stages[index]),
                  if (index < stages.length - 1)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Icon(
                        Icons.arrow_downward,
                        color: Color(0xFF7FA7FF),
                      ),
                    ),
                ],
              ),
            ),
          );
        }
        return Row(
          children: <Widget>[
            for (var index = 0; index < stages.length; index++) ...<Widget>[
              Expanded(child: _WalkthroughStage(data: stages[index])),
              if (index < stages.length - 1)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 18),
                  child: Icon(
                    Icons.arrow_forward,
                    color: Color(0xFF7FA7FF),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _WalkthroughStageData {
  const _WalkthroughStageData(this.icon, this.title, this.body);

  final IconData icon;
  final String title;
  final String body;
}

class _WalkthroughStage extends StatelessWidget {
  const _WalkthroughStage({required this.data});

  final _WalkthroughStageData data;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            color: const Color(0xFF172A4C),
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF35568F)),
          ),
          child: Icon(data.icon, color: const Color(0xFF7FA7FF), size: 27),
        ),
        const SizedBox(height: 14),
        Text(
          data.title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            letterSpacing: .9,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          data.body,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFFB9C7DA),
            fontSize: 12,
            height: 1.4,
          ),
        ),
      ],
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
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double columnWidth =
                constraints.maxWidth < 538 ? constraints.maxWidth : 480;
            return Wrap(
              spacing: 58,
              runSpacing: 42,
              children: <Widget>[
                SizedBox(
                  width: columnWidth,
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
                        style:
                            Theme.of(context).textTheme.headlineLarge?.copyWith(
                                  color: Colors.white,
                                ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Your PDF lives in private storage. Unpublishing stops '
                        'new public resolutions. Replace or delete the file '
                        'from your owner dashboard.',
                        style: TextStyle(
                          color: Color(0xFFB9C2D0),
                          fontSize: 17,
                          height: 1.55,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: columnWidth,
                  child: const Column(
                    children: <Widget>[
                      _ControlRow(
                        Icons.visibility_outlined,
                        'Preview before publish',
                      ),
                      _ControlRow(
                        Icons.swap_horiz,
                        'Replace without changing the link',
                      ),
                      _ControlRow(
                        Icons.visibility_off_outlined,
                        'Unpublish at any time',
                      ),
                      _ControlRow(
                        Icons.analytics_outlined,
                        'Owner-only view insights',
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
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
    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(.72, -.5),
          radius: 1.25,
          colors: <Color>[
            Color(0xFF17305B),
            Color(0xFF0D1C35),
            Color(0xFF09162B),
          ],
        ),
      ),
      child: PageWidth(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 94),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool stacked = constraints.maxWidth < 820;
            final Widget copy = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'CV VIEW INSIGHTS',
                  style: TextStyle(
                    color: Color(0xFF7FA7FF),
                    fontSize: 11,
                    letterSpacing: 1.8,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Know when your CV\ngets viewed.',
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                        color: Colors.white,
                      ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'See owner-only activity, approximate countries, sources, '
                  'devices and job-specific tracked-link performance. Know '
                  'that the public CV loaded—never a guessed visitor identity.',
                  style: TextStyle(
                    color: Color(0xFFC3CEE0),
                    fontSize: 17,
                    height: 1.55,
                  ),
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
                const SizedBox(height: 24),
                FilledButton.icon(
                  key: const Key('landing-insights-cta'),
                  onPressed: () => context.go('/demo/insights'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF7FA7FF),
                    foregroundColor: AppColors.ink,
                  ),
                  icon: const Icon(Icons.insights_outlined),
                  label: const Text('Open insights demo'),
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
      child: Column(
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
          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: Color(0xFFEAF0FF),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.link,
                  size: 17,
                  color: AppColors.cobalt,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Acme — Software Engineer',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Private tracked-link label · hidden from visitors',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.slate,
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                '5 views',
                style: TextStyle(
                  color: AppColors.cobalt,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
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

class _ReferralSection extends StatelessWidget {
  const _ReferralSection();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      key: const Key('landing-referral-section'),
      color: const Color(0xFFF4F7FC),
      child: PageWidth(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 88),
        child: Column(
          children: <Widget>[
            const Text(
              'REFER & UNLOCK CV VIEW INSIGHTS',
              style: TextStyle(
                color: AppColors.cobalt,
                fontSize: 11,
                letterSpacing: 1.8,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Invite friends. Unlock view insights.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 14),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: const Text(
                'Share your personal invite link and help another job seeker '
                'claim a memorable URL. A referral becomes verified after they '
                'claim their CVHere link. Verified referrals count toward free '
                'CV View Insights access.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.slate,
                  fontSize: 17,
                  height: 1.55,
                ),
              ),
            ),
            const SizedBox(height: 36),
            const Wrap(
              spacing: 14,
              runSpacing: 14,
              alignment: WrapAlignment.center,
              children: <Widget>[
                _ReferralMilestone(
                  count: '5 referrals',
                  reward: '6 months free',
                  icon: Icons.groups_outlined,
                  featured: true,
                ),
                _ReferralMilestone(
                  count: '8 referrals',
                  reward: '1 year free',
                  icon: Icons.workspace_premium_outlined,
                ),
                _ReferralMilestone(
                  count: '10 referrals',
                  reward: '3 years free',
                  icon: Icons.auto_awesome_outlined,
                ),
              ],
            ),
            const SizedBox(height: 28),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final bool compactAction = constraints.maxWidth < 380;
                return FilledButton.icon(
                  key: const Key('landing-referral-cta'),
                  onPressed: () => context.go('/signup'),
                  icon: const Icon(Icons.person_add_alt_1),
                  label: Text(
                    compactAction
                        ? 'Start referring'
                        : 'Claim my link & start referring',
                  ),
                );
              },
            ),
            const SizedBox(height: 14),
            const Text(
              'Launch rewards will activate when backend entitlement '
              'enforcement is connected. Existing verified referrals will '
              'still count.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.slate, fontSize: 12),
            ),
            const SizedBox(height: 8),
            const Text(
              '100-user launch goal: CV View Insights will open to everyone '
              'for a limited promotional period, with dates announced in app.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.cobalt,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReferralMilestone extends StatelessWidget {
  const _ReferralMilestone({
    required this.count,
    required this.reward,
    required this.icon,
    this.featured = false,
  });

  final String count;
  final String reward;
  final IconData icon;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 260,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: featured ? AppColors.ink : Colors.white,
        border: Border.all(
          color: featured ? AppColors.ink : const Color(0xFFD8E0ED),
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x120D1C35),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: <Widget>[
          Icon(
            icon,
            color: featured ? const Color(0xFF7FA7FF) : AppColors.cobalt,
            size: 28,
          ),
          const SizedBox(height: 18),
          Text(
            count.toUpperCase(),
            style: TextStyle(
              color: featured ? const Color(0xFFB9C2D0) : AppColors.slate,
              fontSize: 10,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            reward,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: featured ? Colors.white : AppColors.ink,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'CV View Insights access',
            style: TextStyle(
              color: featured ? const Color(0xFF7FA7FF) : AppColors.cobalt,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _Feedback extends StatefulWidget {
  const _Feedback();

  @override
  State<_Feedback> createState() => _FeedbackState();
}

class _FeedbackState extends State<_Feedback> {
  static const List<_FeedbackEntry> _entries = <_FeedbackEntry>[
    _FeedbackEntry(
      '“The link felt more deliberate than another attachment in a long email thread.”',
      'Samira K. · Product designer',
    ),
    _FeedbackEntry(
      '“I replaced my PDF after a typo and did not have to resend a new URL.”',
      'Rafi N. · Graduate engineer',
    ),
    _FeedbackEntry(
      '“The recruiter view stays out of the way. That is exactly what I wanted.”',
      'Tania M. · Data analyst',
    ),
  ];

  final PageController _controller = PageController();
  Timer? _timer;
  int _activeIndex = 0;
  bool _hovering = false;
  bool _dragging = false;
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    _restartAutoplay();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _restartAutoplay() {
    _timer?.cancel();
    if (_reduceMotion || _hovering || _dragging) return;
    _timer = Timer.periodic(const Duration(milliseconds: 4800), (_) {
      _showPage((_activeIndex + 1) % _entries.length, restartTimer: false);
    });
  }

  void _showPage(int index, {bool restartTimer = true}) {
    if (!_controller.hasClients) return;
    if (_reduceMotion) {
      _controller.jumpToPage(index);
    } else {
      _controller.animateToPage(
        index,
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
      );
    }
    if (restartTimer) _restartAutoplay();
  }

  bool _handleScroll(ScrollNotification notification) {
    if (notification is ScrollStartNotification &&
        notification.dragDetails != null) {
      _dragging = true;
      _timer?.cancel();
    } else if (notification is ScrollEndNotification && _dragging) {
      _dragging = false;
      _restartAutoplay();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final bool narrow = MediaQuery.sizeOf(context).width < 620;
    return MouseRegion(
      onEnter: (_) {
        _hovering = true;
        _timer?.cancel();
      },
      onExit: (_) {
        _hovering = false;
        _restartAutoplay();
      },
      child: Column(
        children: <Widget>[
          SizedBox(
            height: narrow ? 304 : 188,
            child: NotificationListener<ScrollNotification>(
              onNotification: _handleScroll,
              child: PageView.builder(
                key: const Key('feedback-carousel'),
                controller: _controller,
                itemCount: _entries.length,
                onPageChanged: (int index) {
                  setState(() => _activeIndex = index);
                },
                itemBuilder: (BuildContext context, int index) {
                  final _FeedbackEntry entry = _entries[index];
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 820),
                      child: Padding(
                        padding: const EdgeInsets.only(right: 20),
                        child: _Quote(
                          quote: entry.quote,
                          person: entry.person,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: <Widget>[
              Text(
                '${_activeIndex + 1} / ${_entries.length}',
                key: const Key('feedback-position'),
                style: const TextStyle(
                  color: AppColors.slate,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 18),
              ...List<Widget>.generate(
                _entries.length,
                (int index) => Semantics(
                  button: true,
                  label: 'Show feedback ${index + 1}',
                  child: InkWell(
                    key: Key('feedback-dot-$index'),
                    onTap: () => _showPage(index),
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: AnimatedContainer(
                        duration: _reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 220),
                        width: index == _activeIndex ? 22 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: index == _activeIndex
                              ? AppColors.cobalt
                              : const Color(0xFFB7C8F2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const Spacer(),
              IconButton.outlined(
                key: const Key('feedback-previous'),
                tooltip: 'Previous feedback',
                onPressed: () => _showPage(
                  (_activeIndex - 1 + _entries.length) % _entries.length,
                ),
                icon: const Icon(Icons.arrow_back, size: 18),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                key: const Key('feedback-next'),
                tooltip: 'Next feedback',
                onPressed: () =>
                    _showPage((_activeIndex + 1) % _entries.length),
                icon: const Icon(Icons.arrow_forward, size: 18),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeedbackEntry {
  const _FeedbackEntry(this.quote, this.person);

  final String quote;
  final String person;
}

class _Quote extends StatelessWidget {
  const _Quote({
    required this.quote,
    required this.person,
  });

  final String quote;
  final String person;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(left: BorderSide(color: AppColors.cobalt, width: 3)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(left: 22),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              quote,
              style: TextStyle(
                color: AppColors.ink,
                fontFamily: 'Georgia',
                fontSize: MediaQuery.sizeOf(context).width < 620 ? 22 : 28,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 16),
            Text(person, style: const TextStyle(fontSize: 12)),
          ],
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
