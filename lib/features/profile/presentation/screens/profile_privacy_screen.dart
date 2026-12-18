import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_widgets.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../providers/profile_providers.dart';

class ProfilePrivacyScreen extends ConsumerStatefulWidget {
  const ProfilePrivacyScreen({super.key});

  @override
  ConsumerState<ProfilePrivacyScreen> createState() =>
      _ProfilePrivacyScreenState();
}

class _ProfilePrivacyScreenState extends ConsumerState<ProfilePrivacyScreen> {
  bool _saving = false;
  String? _error;

  Future<void> _update(String uid, bool allowed) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(profileRepositoryProvider).setAllowNewChats(uid, allowed);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Couldn’t update your privacy setting.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(accountProvider).value?.uid;
    if (uid == null) {
      return const Scaffold(
        body: LoadingView(message: 'Opening privacy settings…'),
      );
    }
    final setting = allowNewChatsProvider(uid);
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 590),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (_error case final message?) ...[
                InlineNotice(message),
                const SizedBox(height: 12),
              ],
              AppCard(
                child: ref
                    .watch(setting)
                    .when(
                      loading: () => const LoadingView(
                        message: 'Loading privacy settings…',
                      ),
                      error: (_, _) => ErrorState(
                        title: 'Couldn’t load your privacy setting',
                        message: 'Check your connection and try again.',
                        onRetry: () => ref.invalidate(setting),
                      ),
                      data: (allowed) => SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Allow new conversations'),
                        subtitle: const Text(
                          'Neighbors in your communities can start a private conversation with you. Existing chats stay available.',
                        ),
                        value: allowed,
                        onChanged: _saving
                            ? null
                            : (next) => _update(uid, next),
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
