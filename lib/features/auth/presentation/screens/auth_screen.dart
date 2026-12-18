import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/firebase/firebase_services.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_feedback.dart';
import '../widgets/auth_frame.dart';

enum AuthForm { signIn, register, reset }

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen(this.mode, {super.key, this.initialEmail});
  final AuthForm mode;
  final String? initialEmail;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  final _password = TextEditingController();
  bool _obscured = true;
  bool _busy = false;
  bool _googleBusy = false;
  String? _notice;
  bool _noticeIsError = true;

  bool get _isLocked => _busy || _googleBusy;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _perform({bool google = false}) async {
    if (_isLocked || (!google && !_form.currentState!.validate())) return;
    if (!google) FocusScope.of(context).unfocus();
    setState(() {
      _busy = !google;
      _googleBusy = google;
      _notice = null;
    });
    try {
      final auth = ref.read(authRepositoryProvider);
      final email = _email.text.trim();
      if (google) {
        await auth.signInWithGoogle();
      } else {
        switch (widget.mode) {
          case AuthForm.signIn:
            await auth.signIn(email, _password.text);
            TextInput.finishAutofillContext();
          case AuthForm.register:
            await auth.register(email, _password.text);
            TextInput.finishAutofillContext();
          case AuthForm.reset:
            await auth.sendPasswordReset(email);
            if (mounted) {
              setState(() {
                _noticeIsError = false;
                _notice = 'If an account uses this email, a reset link is on its way.';
              });
            }
        }
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _noticeIsError = true;
          _notice = authMessage(error);
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _googleBusy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final signIn = widget.mode == AuthForm.signIn;
    final register = widget.mode == AuthForm.register;
    final reset = widget.mode == AuthForm.reset;
    final (title, description, button) = switch (widget.mode) {
      AuthForm.signIn => (
        'Welcome home.',
        'Sign in to your neighborhood.',
        'Sign in',
      ),
      AuthForm.register => (
        'Join Neighborly',
        'Create an account to meet and help neighbors.',
        'Create account',
      ),
      AuthForm.reset => (
        'Reset your password',
        'Enter your account email to receive a reset link.',
        'Send reset link',
      ),
    };

    return AuthFrame(
      showHero: signIn,
      child: AutofillGroup(
        onDisposeAction: AutofillContextAction.cancel,
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!signIn)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _isLocked ? null : () => context.go('/sign-in'),
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Back to sign in'),
                  ),
                ),
              Text(title, style: theme.textTheme.headlineLarge),
              const SizedBox(height: 6),
              Text(
                description,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              if (_notice case final message?) ...[
                InlineNotice(message, error: _noticeIsError),
                const SizedBox(height: 15),
              ],
              AppTextField(
                controller: _email,
                label: 'Email address',
                enabled: !_isLocked,
                keyboardType: TextInputType.emailAddress,
                autofillHints: [
                  reset ? AutofillHints.email : AutofillHints.username,
                ],
                textInputAction: reset
                    ? TextInputAction.done
                    : TextInputAction.next,
                onSubmitted: reset ? (_) => _perform() : null,
                validator: validateEmail,
              ),
              if (!reset) ...[
                const SizedBox(height: 14),
                AppTextField(
                  controller: _password,
                  label: 'Password',
                  enabled: !_isLocked,
                  obscureText: _obscured,
                  autofillHints: [
                    register
                        ? AutofillHints.newPassword
                        : AutofillHints.password,
                  ],
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _perform(),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Enter your password.';
                    }
                    if (register && value.length < 8) {
                      return 'Use at least 8 characters.';
                    }
                    return null;
                  },
                  suffixIcon: IconButton(
                    tooltip: _obscured ? 'Show password' : 'Hide password',
                    onPressed: () => setState(() => _obscured = !_obscured),
                    icon: Icon(
                      _obscured
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
              ],
              if (signIn)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _isLocked
                        ? null
                        : () => context.go(
                            '/reset-password',
                            extra: _email.text.trim(),
                          ),
                    child: const Text('Forgot password?'),
                  ),
                )
              else
                const SizedBox(height: 22),
              AppButton(
                label: button,
                busy: _busy,
                onPressed: _isLocked ? null : _perform,
              ),
              if (!reset && (kIsWeb || !useFirebaseEmulators)) ...[
                const SizedBox(height: 12),
                AppButton(
                  label: 'Continue with Google',
                  outlined: true,
                  busy: _googleBusy,
                  onPressed: _isLocked ? null : () => _perform(google: true),
                  icon: Text(
                    'G',
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
              if (signIn) ...[
                if (useFirebaseEmulators) ...[
                  const SizedBox(height: 12),
                  AppButton(
                    label: 'Try the local demo',
                    outlined: true,
                    onPressed: _isLocked
                        ? null
                        : () {
                            _email.text = 'maya@example.test';
                            _password.text = 'neighborly-demo-only';
                            _perform();
                          },
                    icon: const Icon(Icons.play_circle_outline, size: 20),
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text('New to Neighborly?'),
                    TextButton(
                      onPressed: _isLocked
                          ? null
                          : () => context.go(
                              '/register',
                              extra: _email.text.trim(),
                            ),
                      child: const Text('Create an account'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
