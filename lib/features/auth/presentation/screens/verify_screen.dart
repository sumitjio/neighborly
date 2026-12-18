import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_widgets.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_feedback.dart';
import '../widgets/auth_frame.dart';

enum _VerificationAction { send, check, exit }

class VerifyScreen extends ConsumerStatefulWidget {
  const VerifyScreen({super.key});

  @override
  ConsumerState<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends ConsumerState<VerifyScreen> {
  _VerificationAction? _pending;
  String? _notice;
  bool _error = false;
  bool _sent = false;

  Future<void> _run(_VerificationAction action) async {
    if (_pending != null) return;
    setState(() {
      _pending = action;
      _notice = null;
    });
    try {
      final auth = ref.read(authRepositoryProvider);
      switch (action) {
        case _VerificationAction.send:
          await auth.sendVerification();
          if (!mounted) return;
          setState(() {
            _sent = true;
            _error = false;
            _notice =
                'Verification email sent. Check your inbox and spam folder.';
          });
        case _VerificationAction.check:
          final verified = await auth.refreshVerification();
          if (!mounted || verified) return;
          setState(() {
            _error = true;
            _notice = 'Your email is still awaiting verification. Open the link and check again.';
          });
        case _VerificationAction.exit:
          await auth.signOut();
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = true;
          _notice = authMessage(error);
        });
      }
    } finally {
      if (mounted) setState(() => _pending = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = ref.watch(accountProvider).value?.email;
    final theme = Theme.of(context);
    return AuthFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(
            Icons.mark_email_unread_outlined,
            size: 48,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 18),
          Text('Verify your email', style: theme.textTheme.headlineLarge),
          const SizedBox(height: 8),
          Text(
            email == null
                ? 'Send a verification link, then open it to finish setting up your account.'
                : 'Send a verification link to $email, then open it to continue.',
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 20),
          if (_notice case final message?) ...[
            InlineNotice(message, error: _error),
            const SizedBox(height: 16),
          ],
          AppButton(
            label: _sent
                ? 'Resend verification email'
                : 'Send verification email',
            busy: _pending == _VerificationAction.send,
            onPressed: _pending != null
                ? null
                : () => _run(_VerificationAction.send),
          ),
          const SizedBox(height: 12),
          AppButton(
            label: 'Check verification',
            outlined: true,
            busy: _pending == _VerificationAction.check,
            onPressed: _pending != null
                ? null
                : () => _run(_VerificationAction.check),
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: _pending != null
                ? null
                : () => _run(_VerificationAction.exit),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
  }
}
