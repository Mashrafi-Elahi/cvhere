import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'hosting/host_models.dart';
import 'screens/auth_page.dart';
import 'screens/blog_page.dart';
import 'screens/host_page.dart';
import 'screens/insights_demo_page.dart';
import 'screens/landing_page.dart';
import 'screens/not_found_page.dart';
import 'screens/profile_page.dart';
import 'screens/public_cv_page.dart';
import 'screens/report_page.dart';
import 'screens/settings_page.dart';
import 'services/username_policy.dart';

GoRouter createCvHereRouter() {
  return GoRouter(
    debugLogDiagnostics: false,
    redirect: (BuildContext context, GoRouterState state) {
      final ({String username, HostedDocumentKind kind})? subdomainDocument =
          _documentFromSubdomain(Uri.base.host);
      if (subdomainDocument != null &&
          !state.uri.path.startsWith('/u/') &&
          !state.uri.path.startsWith('/r/') &&
          !state.uri.path.startsWith('/report/')) {
        final Map<String, String> query = <String, String>{
          if (state.uri.queryParameters['source'] case final String source)
            'source': source,
          if (state.uri.queryParameters['t'] case final String tracking)
            't': tracking,
        };
        return Uri(
          path:
              '/${subdomainDocument.kind.routeSegment}/${subdomainDocument.username}',
          queryParameters: query.isEmpty ? null : query,
        ).toString();
      }
      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: '/',
        builder: (BuildContext context, GoRouterState state) =>
            const LandingPage(),
      ),
      GoRoute(
        path: '/host',
        builder: (BuildContext context, GoRouterState state) => HostPage(
          key: ValueKey<String>(state.uri.toString()),
          initialKind: state.uri.queryParameters['type'] == 'resume'
              ? HostedDocumentKind.resume
              : HostedDocumentKind.cv,
        ),
      ),
      GoRoute(
        path: '/blog',
        builder: (BuildContext context, GoRouterState state) =>
            const BlogPage(),
      ),
      GoRoute(
        path: '/demo/insights',
        builder: (BuildContext context, GoRouterState state) =>
            const InsightsDemoPage(),
      ),
      GoRoute(
        path: '/login',
        builder: (BuildContext context, GoRouterState state) => AuthPage(
          mode: AuthPageMode.login,
          referrer: _validReferrer(state.uri.queryParameters['ref']),
        ),
      ),
      GoRoute(
        path: '/signup',
        builder: (BuildContext context, GoRouterState state) => AuthPage(
          mode: AuthPageMode.signup,
          referrer: _validReferrer(state.uri.queryParameters['ref']),
        ),
      ),
      GoRoute(
        path: '/profile',
        builder: (BuildContext context, GoRouterState state) => ProfilePage(
          referrer: _validReferrer(state.uri.queryParameters['ref']),
        ),
      ),
      GoRoute(
        path: '/u/:username',
        builder: (BuildContext context, GoRouterState state) => PublicCvPage(
          username: state.pathParameters['username']!.toLowerCase(),
          source: state.uri.queryParameters['source'],
          trackingCode: state.uri.queryParameters['t'],
        ),
      ),
      GoRoute(
        path: '/r/:username',
        builder: (BuildContext context, GoRouterState state) => PublicCvPage(
          username: state.pathParameters['username']!.toLowerCase(),
          documentKind: HostedDocumentKind.resume,
          source: state.uri.queryParameters['source'],
          trackingCode: state.uri.queryParameters['t'],
        ),
      ),
      GoRoute(
        path: '/report/:username',
        builder: (BuildContext context, GoRouterState state) => ReportPage(
          username: state.pathParameters['username']!.toLowerCase(),
          documentKind: state.uri.queryParameters['kind'] == 'resume'
              ? HostedDocumentKind.resume
              : HostedDocumentKind.cv,
        ),
      ),
      GoRoute(
        path: '/settings',
        builder: (BuildContext context, GoRouterState state) =>
            const SettingsPage(),
      ),
    ],
    errorBuilder: (BuildContext context, GoRouterState state) =>
        NotFoundPage(location: state.uri.toString()),
  );
}

String? _validReferrer(String? value) {
  if (value == null || !UsernamePolicy.isValid(value)) return null;
  return UsernamePolicy.normalize(value);
}

({String username, HostedDocumentKind kind})? _documentFromSubdomain(
  String host,
) {
  final String normalized = host.toLowerCase().split(':').first;
  if (!normalized.endsWith('.cvhere.me')) return null;
  final String label =
      normalized.substring(0, normalized.length - '.cvhere.me'.length);
  if (label.isEmpty || label.contains('.')) return null;
  final HostedDocumentKind kind = label.startsWith('resume-')
      ? HostedDocumentKind.resume
      : HostedDocumentKind.cv;
  final String username =
      kind == HostedDocumentKind.resume ? label.substring(7) : label;
  if (!UsernamePolicy.isValid(username)) return null;
  return (username: username, kind: kind);
}
