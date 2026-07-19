import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app_theme.dart';
import '../hosting/cvhere_controller.dart';
import '../hosting/host_models.dart';
import '../widgets/brand_shell.dart';
import '../widgets/cvhere_scope.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final CvHereController controller = CvHereScope.controllerOf(context);
    final AccountIdentity? account = controller.account;
    return Scaffold(
      body: Column(
        children: <Widget>[
          const BrandHeader(compact: true),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 44),
              child: PageWidth(
                maxWidth: 760,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Account & privacy',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Control your session, publication and account status.',
                    ),
                    const SizedBox(height: 24),
                    const ControllerMessage(),
                    if (!controller.onlineServicesAvailable)
                      _SettingsSection(
                        title: 'Online services unavailable',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Text(
                              'Supabase build-time values are missing. No '
                              'account or private storage request can be made.',
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed: () => context.go('/u/demo'),
                              child: const Text('View guest demo'),
                            ),
                          ],
                        ),
                      )
                    else if (account == null)
                      _SettingsSection(
                        title: 'Login required',
                        child: FilledButton(
                          onPressed: () => context.go('/login'),
                          child: const Text('Login'),
                        ),
                      )
                    else ...<Widget>[
                      _SettingsSection(
                        title: 'Account',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              account.email,
                              style: const TextStyle(
                                color: AppColors.ink,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              account.emailVerified
                                  ? 'Email verified'
                                  : 'Email verification pending',
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: <Widget>[
                                OutlinedButton(
                                  onPressed: controller.busy
                                      ? null
                                      : () => controller.requestPasswordReset(
                                            account.email,
                                          ),
                                  child: const Text('Request password reset'),
                                ),
                                OutlinedButton(
                                  onPressed: () => context.go('/profile'),
                                  child: const Text('Back to profile'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: controller.busy
                                      ? null
                                      : () async {
                                          final bool success =
                                              await controller.signOut();
                                          if (context.mounted && success) {
                                            context.go('/');
                                          }
                                        },
                                  icon: const Icon(Icons.logout),
                                  label: const Text('Logout'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const _SettingsSection(
                        title: 'CV View Insights privacy',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'CVHere stores approximate country, source, '
                              'device category and an opaque anonymous visitor '
                              'hash. It does not store raw IP addresses.',
                            ),
                            SizedBox(height: 10),
                            Text(
                              'Owner views and known bots are excluded. Clearing '
                              'browser storage may cause the same visitor to be '
                              'counted again. Raw events are retained for a '
                              'limited period before daily aggregation.',
                            ),
                          ],
                        ),
                      ),
                      _SettingsSection(
                        title: 'Danger zone',
                        danger: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Text(
                              'An account deletion request immediately '
                              'unpublishes your CV and deactivates public '
                              'resolution. Final identity deletion follows the '
                              'configured backend process.',
                            ),
                            const SizedBox(height: 14),
                            FilledButton.icon(
                              key: const Key('delete-account-request'),
                              onPressed: controller.busy
                                  ? null
                                  : () => _confirmDeletion(
                                        context,
                                        controller,
                                      ),
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.red.shade800,
                              ),
                              icon: const Icon(Icons.person_remove_outlined),
                              label: const Text('Request account deletion'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeletion(
    BuildContext context,
    CvHereController controller,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Request account deletion?'),
        content: const Text(
          'This unpublishes the CV and disables the account. This action is not '
          'a substitute for exporting anything you want to keep.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade800),
            child: const Text('Confirm request'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final bool success = await controller.requestAccountDeletion();
    if (context.mounted && success) context.go('/');
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.title,
    required this.child,
    this.danger = false,
  });

  final String title;
  final Widget child;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.paper,
        border: Border.all(
          color: danger ? const Color(0xFFF1B6B6) : AppColors.border,
        ),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: TextStyle(
              color: danger ? Colors.red.shade900 : AppColors.ink,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}
