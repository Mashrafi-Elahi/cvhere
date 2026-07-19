import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../app_theme.dart';
import '../hosting/link_actions.dart';
import 'cvhere_scope.dart';

const String cvHereRepositoryUrl = 'https://github.com/Mashrafi-Elahi/cvhere';
const String cvHereDeveloperUrl = 'https://github.com/Mashrafi-Elahi';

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
    final bool narrow = MediaQuery.sizeOf(context).width < 1100;
    final bool signedIn = CvHereScope.controllerOf(context).isAuthenticated;
    return Material(
      color: AppColors.paper,
      child: SafeArea(
        bottom: false,
        child: Container(
          height: compact ? 68 : 76,
          padding: EdgeInsets.symmetric(horizontal: narrow ? 18 : 34),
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
                      width: 147,
                      height: 30,
                      child: SvgPicture.asset(
                        'assets/cvhere-header.svg',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              ),
              const Spacer(),
              if (!narrow && !compact) ...<Widget>[
                TextButton(
                  onPressed: onHowItWorks ?? () => context.go('/'),
                  child: const Text('How it works'),
                ),
                TextButton(
                  onPressed: () => context.go('/u/demo'),
                  child: const Text('View demo'),
                ),
                TextButton(
                  onPressed: () =>
                      LinkActions.open(Uri.parse(cvHereRepositoryUrl)),
                  child: const Text('Open source'),
                ),
                const SizedBox(width: 10),
              ],
              if (showAccountActions) ...<Widget>[
                if (!narrow)
                  TextButton(
                    key: const Key('header-login'),
                    onPressed: () =>
                        context.go(signedIn ? '/profile' : '/login'),
                    child: Text(signedIn ? 'My profile' : 'Login'),
                  ),
                const SizedBox(width: 8),
                FilledButton(
                  key: const Key('header-host'),
                  onPressed: () => context.go('/host'),
                  child: Text(narrow ? 'Host CV' : 'Host my CV'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class DarkFooter extends StatelessWidget {
  const DarkFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.ink,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 48, 24, 36),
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
                    final bool stacked = constraints.maxWidth < 820;
                    final Widget brand = Column(
                      crossAxisAlignment: stacked
                          ? CrossAxisAlignment.center
                          : CrossAxisAlignment.start,
                      children: <Widget>[
                        SvgPicture.asset(
                          'assets/cvhere-logo-dark.svg',
                          width: 180,
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'A clean home for the résumé you already trust.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFFB9C2D0),
                            height: 1.5,
                          ),
                        ),
                      ],
                    );
                    final Widget credit = Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Text(
                          'Built by Mashrafi Elahi',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFFB9C2D0),
                            fontSize: 12,
                          ),
                        ),
                        TextButton(
                          key: const Key('footer-talk-to-developer'),
                          onPressed: () => LinkActions.open(
                            Uri.parse(cvHereDeveloperUrl),
                          ),
                          child: const Text(
                            'Talk to the developer',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    );
                    final Widget links = Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      children: <Widget>[
                        TextButton(
                          onPressed: () => context.go('/settings'),
                          child: const Text(
                            'Privacy & settings',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                        TextButton(
                          onPressed: () =>
                              LinkActions.open(Uri.parse(cvHereRepositoryUrl)),
                          child: const Text(
                            'GitHub',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    );

                    if (stacked) {
                      return Column(
                        children: <Widget>[
                          brand,
                          const SizedBox(height: 28),
                          credit,
                          const SizedBox(height: 14),
                          links,
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(child: brand),
                        Expanded(child: Center(child: credit)),
                        Expanded(
                          child: Align(
                            alignment: Alignment.topRight,
                            child: links,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 36),
                const Divider(color: Color(0xFF344054)),
                const SizedBox(height: 18),
                const Text(
                  '© 2026 CVHere · Version 1.1',
                  style: TextStyle(color: Color(0xFF98A2B3), fontSize: 12),
                ),
              ],
            ),
          ),
        ),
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
