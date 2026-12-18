import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'admin_api.dart';
import 'admin_workspace.dart';

class AdminLoginGate extends StatefulWidget {
  const AdminLoginGate({super.key, required this.api});
  final AdminApi api;

  @override
  State<AdminLoginGate> createState() => _AdminLoginGateState();
}

class _AdminLoginGateState extends State<AdminLoginGate> {
  late final _session = widget.api.auth.idTokenChanges().asyncMap((user) async {
    if (user == null) return (user: user, allowed: false);
    final token = await user.getIdTokenResult();
    return (
      user: user,
      allowed:
          token.claims?['admin'] == true &&
          token.claims?['email_verified'] == true,
    );
  });

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _session,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return AdminStateView(
          title: 'Couldn’t verify administrator access',
          message: 'Check your connection and sign in again.',
          retry: widget.api.auth.signOut,
        );
      }
      final session = snapshot.data;
      if (session == null) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (session.user == null) return AdminLogin(api: widget.api);
      if (!session.allowed) {
        return AdminStateView(
          title: 'Administrator access required',
          message:
              'Sign in with a verified account that has administrator access.',
          retry: widget.api.auth.signOut,
          action: 'Sign out',
        );
      }
      return AdminWorkspace(
        key: ValueKey(session.user!.uid),
        api: widget.api,
        user: session.user!,
      );
    },
  );
}

class AdminLogin extends StatefulWidget {
  const AdminLogin({super.key, required this.api});
  final AdminApi api;

  @override
  State<AdminLogin> createState() => _AdminLoginState();
}

class _AdminLoginState extends State<AdminLogin> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_busy) return;
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Enter your administrator email and password.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.auth.signInWithEmailAndPassword(
        email: _email.text.trim(),
        password: _password.text,
      );
    } on FirebaseAuthException catch (error) {
      if (mounted) {
        setState(
          () => _error = error.code == 'network-request-failed'
              ? 'Check your connection and try again.'
              : 'Couldn’t sign in with those credentials.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(30),
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: CircleAvatar(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: theme.colorScheme.onPrimary,
                          child: const Icon(Icons.holiday_village_outlined),
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        'Neighborly Administration',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text('Use your administrator account to sign in.'),
                      const SizedBox(height: 20),
                      if (_error case final error?) ...[
                        Text(
                          error,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextField(
                        controller: _email,
                        enabled: !_busy,
                        autofillHints: const [AutofillHints.username],
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email address',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _password,
                        enabled: !_busy,
                        obscureText: true,
                        autofillHints: const [AutofillHints.password],
                        decoration: const InputDecoration(
                          labelText: 'Password',
                        ),
                        onSubmitted: (_) => _login(),
                      ),
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed: _busy ? null : _login,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          child: Text(_busy ? 'Signing in…' : 'Sign in'),
                        ),
                      ),
                      if (const bool.fromEnvironment('FIREBASE_EMULATORS')) ...[
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _busy
                              ? null
                              : () {
                                  _email.text = 'admin@example.test';
                                  _password.text = 'neighborly-demo-only';
                                  _login();
                                },
                          icon: const Icon(Icons.play_circle_outline),
                          label: const Text('Try the local admin demo'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
