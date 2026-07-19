import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app_theme.dart';
import '../hosting/link_actions.dart';
import 'cvhere_scope.dart';

const String cvHereRepositoryUrl = 'https://github.com/Mashrafi-Elahi/cvhere';
const String cvHereDeveloperUrl = 'https://github.com/Mashrafi-Elahi';
const String cvHereIssuesUrl =
    'https://github.com/Mashrafi-Elahi/cvhere/issues';

enum _HeaderDestination {
  howItWorks,
  blog,
  demo,
  account,
}

class BrandHeader extends StatelessWidget {
  const BrandHeader({
    super.key,
    this.compact = false,
    this.showAccountActions = true,
    this.onHowItWorks,
  });

  final bool compact;
  final bool showAccountActions;
  final VoidCallback? onHowItWorks;

  @override
  Widget build(BuildContext context) {
    final bool signedIn = CvHereScope.controllerOf(context).isAuthenticated;
    return Material(
      color: AppColors.paper,
      child: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double fullNavigationBreakpoint = signedIn ? 1080 : 900;
            final bool fullNavigation =
                !compact && constraints.maxWidth >= fullNavigationBreakpoint;
            final bool inlineAccount = showAccountActions &&
                constraints.maxWidth >= (compact ? 620 : 900);
            final bool showMenu = (!compact && !fullNavigation) ||
                (showAccountActions && !inlineAccount);
            final bool small = constraints.maxWidth < 520;

            void handleMenuSelection(_HeaderDestination destination) {
              switch (destination) {
                case _HeaderDestination.howItWorks:
                  (onHowItWorks ?? () => context.go('/'))();
                  return;
                case _HeaderDestination.blog:
                  context.go('/blog');
                  return;
                case _HeaderDestination.demo:
                  context.go('/u/demo');
                  return;
                case _HeaderDestination.account:
                  context.go(signedIn ? '/profile' : '/login');
                  return;
              }
            }

            return Container(
              height: compact ? 68 : 76,
              padding: EdgeInsets.symmetric(horizontal: small ? 14 : 34),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.border),
                ),
              ),
              child: Row(
                children: <Widget>[
                  Semantics(
                    button: true,
                    label: 'CVHere home',
                    child: InkWell(
                      key: const Key('brand-logo'),
                      onTap: () => context.go('/'),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: SizedBox(
                          width: small ? 124 : 150,
                          height: 30,
                          child: _CvHereWordmark(
                            markSize: small ? 24 : 30,
                            fontSize: small ? 16 : 19,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (fullNavigation) ...<Widget>[
                    TextButton(
                      key: const Key('header-how-it-works'),
                      onPressed: onHowItWorks ?? () => context.go('/'),
                      child: const Text('How it works'),
                    ),
                    TextButton(
                      key: const Key('header-blog'),
                      onPressed: () => context.go('/blog'),
                      child: const Text('Blog'),
                    ),
                    TextButton(
                      key: const Key('header-view-demo'),
                      onPressed: () => context.go('/u/demo'),
                      child: const Text('View demo'),
                    ),
                    const SizedBox(width: 10),
                  ],
                  if (inlineAccount)
                    TextButton(
                      key: const Key('header-login'),
                      onPressed: () =>
                          context.go(signedIn ? '/profile' : '/login'),
                      child: Text(signedIn ? 'My profile' : 'Login'),
                    ),
                  if (showMenu)
                    PopupMenuButton<_HeaderDestination>(
                      key: const Key('header-menu'),
                      tooltip: 'Open navigation',
                      icon: const Icon(Icons.menu),
                      onSelected: handleMenuSelection,
                      itemBuilder: (BuildContext context) =>
                          <PopupMenuEntry<_HeaderDestination>>[
                        if (!compact)
                          const PopupMenuItem<_HeaderDestination>(
                            key: Key('header-menu-blog'),
                            value: _HeaderDestination.blog,
                            child: Text('Blog'),
                          ),
                        if (!compact)
                          const PopupMenuItem<_HeaderDestination>(
                            key: Key('header-menu-how-it-works'),
                            value: _HeaderDestination.howItWorks,
                            child: Text('How it works'),
                          ),
                        if (!compact)
                          const PopupMenuItem<_HeaderDestination>(
                            key: Key('header-menu-view-demo'),
                            value: _HeaderDestination.demo,
                            child: Text('View demo'),
                          ),
                        if (showAccountActions && !inlineAccount)
                          PopupMenuItem<_HeaderDestination>(
                            key: const Key('header-menu-account'),
                            value: _HeaderDestination.account,
                            child: Text(signedIn ? 'My profile' : 'Login'),
                          ),
                      ],
                    ),
                  if (showAccountActions) ...<Widget>[
                    SizedBox(width: small ? 4 : 8),
                    FilledButton(
                      key: const Key('header-host'),
                      onPressed: () => context.go('/host'),
                      style: small
                          ? FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                            )
                          : null,
                      child: Text(fullNavigation ? 'Host my CV' : 'Host CV'),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class DarkFooter extends StatelessWidget {
  const DarkFooter({this.onHowItWorks, super.key});

  final VoidCallback? onHowItWorks;

  @override
  Widget build(BuildContext context) {
    final Widget brand = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _CvHereWordmark(
            dark: true,
            markSize: 42,
            fontSize: 24,
          ),
          SizedBox(height: 18),
          Text(
            'One trusted PDF. One clean link for every application.',
            style: TextStyle(
              color: Color(0xFFB9C2D0),
              fontSize: 15,
              height: 1.55,
            ),
          ),
        ],
      ),
    );

    final Widget navigation = Wrap(
      spacing: 54,
      runSpacing: 30,
      children: <Widget>[
        _FooterColumn(
          title: 'Product',
          children: <Widget>[
            _FooterLink(
              key: const Key('footer-how-it-works'),
              label: 'How it works',
              onPressed: onHowItWorks ?? () => context.go('/'),
            ),
            _FooterLink(
              label: 'View demo',
              onPressed: () => context.go('/u/demo'),
            ),
            _FooterLink(
              key: const Key('footer-blog'),
              label: 'Founder blog',
              onPressed: () => context.go('/blog'),
            ),
            _FooterLink(
              label: 'Host my CV',
              onPressed: () => context.go('/host'),
            ),
          ],
        ),
        _FooterColumn(
          title: 'Project',
          children: <Widget>[
            _FooterLink(
              key: const Key('footer-contribute'),
              label: 'Contribute on GitHub',
              onPressed: () => LinkActions.open(Uri.parse(cvHereRepositoryUrl)),
            ),
            _FooterLink(
              label: 'Report an issue',
              onPressed: () => LinkActions.open(Uri.parse(cvHereIssuesUrl)),
            ),
            _FooterLink(
              label: 'Privacy & settings',
              onPressed: () => context.go('/settings'),
            ),
          ],
        ),
        _FooterColumn(
          title: 'Connect',
          children: <Widget>[
            _FooterLink(
              key: const Key('footer-talk-to-developer'),
              label: 'Developer profile',
              onPressed: () => LinkActions.open(Uri.parse(cvHereDeveloperUrl)),
            ),
            _FooterLink(
              label: 'Source code',
              onPressed: () => LinkActions.open(Uri.parse(cvHereRepositoryUrl)),
            ),
          ],
        ),
      ],
    );

    return ColoredBox(
      color: AppColors.ink,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 58, 24, 30),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                LayoutBuilder(
                  builder: (
                    BuildContext context,
                    BoxConstraints constraints,
                  ) {
                    if (constraints.maxWidth < 860) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          brand,
                          const SizedBox(height: 38),
                          navigation,
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(flex: 4, child: brand),
                        const SizedBox(width: 52),
                        Expanded(flex: 7, child: navigation),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 42),
                const Divider(color: Color(0xFF344054)),
                const SizedBox(height: 18),
                const Wrap(
                  spacing: 28,
                  runSpacing: 9,
                  children: <Widget>[
                    Text(
                      '© 2026 CVHere · Version 1.1',
                      style: TextStyle(
                        color: Color(0xFF98A2B3),
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      'Built by Mashrafi Elahi',
                      key: Key('footer-founder-credit'),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Private by default. Public when you choose.',
                      style: TextStyle(
                        color: Color(0xFF98A2B3),
                        fontSize: 12,
                      ),
                    ),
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

class _CvHereWordmark extends StatelessWidget {
  const _CvHereWordmark({
    required this.markSize,
    required this.fontSize,
    this.dark = false,
  });

  final double markSize;
  final double fontSize;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Image.asset(
          'assets/cvhere-icon-48.png',
          width: markSize,
          height: markSize,
          filterQuality: FilterQuality.high,
        ),
        SizedBox(width: markSize * 0.24),
        Text.rich(
          TextSpan(
            children: <InlineSpan>[
              TextSpan(
                  text: 'CV',
                  style: TextStyle(color: dark ? Colors.white : AppColors.ink)),
              TextSpan(
                text: 'Here',
                style: TextStyle(
                  color: dark ? const Color(0xFF7FA7FF) : AppColors.cobalt,
                ),
              ),
            ],
          ),
          maxLines: 1,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.7,
          ),
        ),
      ],
    );
  }
}

class _FooterColumn extends StatelessWidget {
  const _FooterColumn({
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              color: Color(0xFF7FA7FF),
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _FooterLink extends StatelessWidget {
  const _FooterLink({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 7),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        alignment: Alignment.centerLeft,
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 13),
      ),
    );
  }
}

class PageWidth extends StatelessWidget {
  const PageWidth({
    required this.child,
    this.maxWidth = 1180,
    this.padding,
    super.key,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final bool narrow = MediaQuery.sizeOf(context).width < 600;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: padding ??
              EdgeInsets.symmetric(
                horizontal: narrow ? 18 : 32,
              ),
          child: child,
        ),
      ),
    );
  }
}

class ControllerMessage extends StatelessWidget {
  const ControllerMessage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = CvHereScope.controllerOf(context);
    final Object? error = controller.error;
    final String? notice = controller.notice;
    if (error == null && notice == null) return const SizedBox.shrink();
    final bool isError = error != null;
    return Container(
      key: Key(isError ? 'error-message' : 'success-message'),
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isError ? const Color(0xFFFFF0F0) : const Color(0xFFEAF8F2),
        border: Border.all(
          color: isError ? const Color(0xFFF5B7B1) : const Color(0xFF9AD9C2),
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            size: 20,
            color: isError ? Colors.red.shade800 : AppColors.success,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isError ? error.toString() : notice!,
              style: TextStyle(
                color: isError ? Colors.red.shade900 : AppColors.ink,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Dismiss',
            onPressed: controller.clearMessage,
            icon: const Icon(Icons.close, size: 18),
          ),
        ],
      ),
    );
  }
}
