import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app_theme.dart';
import '../hosting/host_models.dart';
import '../services/email_domain_policy.dart';
import '../widgets/brand_shell.dart';
import '../widgets/cvhere_scope.dart';

enum AuthPageMode { login, signup }

class AuthPage extends StatefulWidget {
  const AuthPage({
    required this.mode,
    this.referrer,
    super.key,
  });

  final AuthPageMode mode;
  final String? referrer;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _displayNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;

  bool get _isSignup => widget.mode == AuthPageMode.signup;

  @override
  void dispose() {
    _displayNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = CvHereScope.controllerOf(context);
    return Scaffold(
      body: Column(
        children: <Widget>[
          const BrandHeader(compact: true),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: PageWidth(
                maxWidth: 980,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (MediaQuery.sizeOf(context).width >= 780) ...<Widget>[
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 64, top: 28),
                          child: _AuthPitch(isSignup: _isSignup),
                        ),
                      ),
                    ],
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: AppColors.paper,
                          border: Border.all(color: AppColors.border),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Text(
                                _isSignup
                                    ? 'Create your account'
                                    : 'Welcome back',
                                style:
                                    Theme.of(context).textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _isSignup
                                    ? 'Claim a link and host one résumé PDF free.'
                                    : 'Manage your link, PDF and CV View Insights.',
                              ),
                              if (widget.referrer case final String referrer)
                                Padding(
                                  padding: const EdgeInsets.only(top: 16),
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    color: AppColors.softBlue,
                                    child: Text(
                                      '$referrer invited you. Claim your unique '
                                      'URL before someone else does.',
                                      style: const TextStyle(
                                        color: AppColors.ink,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 24),
                              if (!controller.onlineServicesAvailable)
                                const _ConfigurationNotice(),
                              const ControllerMessage(),
                              if (_isSignup) ...<Widget>[
                                TextFormField(
                                  key: const Key('signup-display-name'),
                                  controller: _displayNameController,
                                  enabled: controller.onlineServicesAvailable,
                                  readOnly: controller.busy,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const <String>[
                                    AutofillHints.name,
                                  ],
                                  decoration: const InputDecoration(
                                    labelText: 'Display name',
                                    hintText: 'Ayesha Rahman',
                                  ),
                                  validator: (String? value) {
                                    if ((value ?? '').trim().length < 2) {
                                      return 'Enter your name.';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),
                              ],
                              TextFormField(
                                key: Key(
                                  _isSignup ? 'signup-email' : 'login-email',
                                ),
                                controller: _emailController,
                                enabled: controller.onlineServicesAvailable,
                                readOnly: controller.busy,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                autofillHints: const <String>[
                                  AutofillHints.email,
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'Email',
                                  hintText: 'you@gmail.com',
                                ),
                                validator: (String? value) =>
                                    EmailDomainPolicy.validationMessage(
                                  value ?? '',
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                key: Key(
                                  _isSignup
                                      ? 'signup-password'
                                      : 'login-password',
                                ),
                                controller: _passwordController,
                                enabled: controller.onlineServicesAvailable,
                                readOnly: controller.busy,
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.done,
                                autofillHints: <String>[
                                  _isSignup
                                      ? AutofillHints.newPassword
                                      : AutofillHints.password,
                                ],
                                onFieldSubmitted: (_) => _submit(),
                                decoration: InputDecoration(
                                  labelText: 'Password',
                                  hintText: _isSignup
                                      ? 'At least 8 characters'
                                      : 'Your password',
                                  suffixIcon: IconButton(
                                    tooltip: _obscurePassword
                                        ? 'Show password'
                                        : 'Hide password',
                                    onPressed: () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                  ),
                                ),
                                validator: (String? value) {
                                  if ((value ?? '').isEmpty) {
                                    return 'Enter your password.';
                                  }
                                  if (_isSignup && (value ?? '').length < 8) {
                                    return 'Use at least 8 characters.';
                                  }
                                  return null;
                                },
                              ),
                              if (!_isSignup)
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    key: const Key('forgot-password'),
                                    onPressed:
                                        controller.onlineServicesAvailable &&
                                                !controller.busy
                                            ? _resetPassword
                                            : null,
                                    child: const Text('Forgot password?'),
                                  ),
                                ),
                              const SizedBox(height: 12),
                              FilledButton(
                                key: Key(
                                  _isSignup ? 'submit-signup' : 'submit-login',
                                ),
                                onPressed: controller.onlineServicesAvailable &&
                                        !controller.busy
                                    ? _submit
                                    : null,
                                child: controller.busy
                                    ? const SizedBox.square(
                                        dimension: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        _isSignup ? 'Create account' : 'Login',
                                      ),
                              ),
                              const SizedBox(height: 22),
                              const Row(
                                children: <Widget>[
                                  Expanded(child: Divider()),
                                  Padding(
                                    padding:
                                        EdgeInsets.symmetric(horizontal: 12),
                                    child: Text('or'),
                                  ),
                                  Expanded(child: Divider()),
                                ],
                              ),
                              const SizedBox(height: 18),
                              OutlinedButton.icon(
                                key: const Key('auth-google'),
                                onPressed: controller.onlineServicesAvailable &&
                                        !controller.busy
                                    ? () => _provider(
                                          AuthProviderKind.google,
                                        )
                                    : null,
                                icon: const Icon(Icons.g_mobiledata, size: 25),
                                label: const Text('Continue with Google'),
                              ),
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                key: const Key('auth-linkedin'),
                                onPressed: controller.onlineServicesAvailable &&
                                        !controller.busy
                                    ? () => _provider(
                                          AuthProviderKind.linkedin,
                                        )
                                    : null,
                                icon: const Text(
                                  'in',
                                  style: TextStyle(
                                    color: AppColors.cobalt,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                label: const Text('Continue with LinkedIn'),
                              ),
                              const SizedBox(height: 20),
                              TextButton(
                                key: Key(
                                  _isSignup
                                      ? 'switch-to-login'
                                      : 'switch-to-signup',
                                ),
                                onPressed: () => context.go(
                                  _authLocation(
                                    _isSignup ? '/login' : '/signup',
                                  ),
                                ),
                                child: Text(
                                  _isSignup
                                      ? 'Already have an account? Login'
                                      : 'New to CVHere? Start free',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final controller = CvHereScope.controllerOf(context);
    final bool succeeded = _isSignup
        ? await controller.signUp(
            email: _emailController.text,
            password: _passwordController.text,
            displayName: _displayNameController.text,
            referrer: widget.referrer,
          )
        : await controller.signIn(
            email: _emailController.text,
            password: _passwordController.text,
          );
    if (!mounted || !succeeded) return;
    if (controller.account?.emailVerified == false) return;
    context.go(_isSignup ? '/host' : '/profile');
  }

  Future<void> _provider(AuthProviderKind provider) async {
    final bool succeeded =
        await CvHereScope.controllerOf(context).signInWithProvider(
      provider,
      referrer: widget.referrer,
    );
    if (mounted && succeeded) {
      // A web OAuth flow navigates away; local demo mode signs in immediately.
      final controller = CvHereScope.controllerOf(context);
      if (controller.isAuthenticated) {
        await controller.registerReferral(widget.referrer);
        if (mounted) context.go('/host');
      }
    }
  }

  Future<void> _resetPassword() async {
    final String? emailError =
        EmailDomainPolicy.validationMessage(_emailController.text);
    if (emailError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(emailError)),
      );
      return;
    }
    await CvHereScope.controllerOf(context)
        .requestPasswordReset(_emailController.text);
  }

  String _authLocation(String path) {
    final String? referrer = widget.referrer;
    if (referrer == null) return path;
    return Uri(
      path: path,
      queryParameters: <String, String>{'ref': referrer},
    ).toString();
  }
}

class _AuthPitch extends StatelessWidget {
  const _AuthPitch({required this.isSignup});

  final bool isSignup;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Text(
          'CVHERE 1.1',
          style: TextStyle(
            color: AppColors.cobalt,
            letterSpacing: 1.8,
            fontWeight: FontWeight.w800,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 18),
        Text(
          isSignup
              ? 'Your résumé deserves a permanent introduction.'
              : 'Your link, document and insights are waiting.',
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: 24),
        const _AuthBenefit(
          Icons.link,
          'Unique URL',
          'cvhere.me/u/your-name',
        ),
        const _AuthBenefit(
          Icons.picture_as_pdf_outlined,
          'Exact PDF preview',
          'Recruiters see the file you approved.',
        ),
        const _AuthBenefit(
          Icons.visibility_outlined,
          'Owner-only insights',
          'Approximate views without fake visitor identities.',
        ),
      ],
    );
  }
}

class _AuthBenefit extends StatelessWidget {
  const _AuthBenefit(this.icon, this.title, this.body);

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, color: AppColors.cobalt),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(body),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfigurationNotice extends StatelessWidget {
  const _ConfigurationNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('auth-not-configured'),
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E7),
        border: Border.all(color: const Color(0xFFE5C46B)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Online account services are not configured',
            style: TextStyle(
              color: AppColors.ink,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'This build needs SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY at '
            'build time. The landing page and guest demo still work.',
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => context.go('/u/demo'),
            child: const Text('Open guest demo'),
          ),
        ],
      ),
    );
  }
}
