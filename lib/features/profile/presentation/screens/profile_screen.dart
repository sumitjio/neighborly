import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/presentation/widgets/auth_feedback.dart';
import '../../../community/presentation/providers/community_providers.dart';
import '../providers/profile_providers.dart';
import '../widgets/user_avatar.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _changingTheme = false;
  bool _signingOut = false;
  String? _error;

  Future<void> _selectTheme(ThemeMode theme) async {
    if (_changingTheme) return;
    setState(() {
      _error = null;
      _changingTheme = true;
    });
    try {
      await ref.read(themeModeProvider.notifier).select(theme);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Your appearance preference could not be saved.',
        );
      }
    } finally {
      if (mounted) setState(() => _changingTheme = false);
    }
  }

  Future<void> _signOut() async {
    if (_signingOut) return;
    setState(() {
      _signingOut = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).signOut();
    } catch (error) {
      if (mounted) setState(() => _error = authMessage(error));
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(accountProvider).value;
    final profile = account == null
        ? null
        : ref.watch(profileProvider(account.uid)).value;
    final mode = ref.watch(themeModeProvider);
    final communityCount = ref.watch(myMembershipsProvider).value?.length;
    final theme = Theme.of(context);
    if (profile == null) {
      return const LoadingView(message: 'Opening your profile…');
    }
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      children: [
        Text('Profile', style: theme.textTheme.headlineLarge),
        const SizedBox(height: 18),
        if (_error case final message?) ...[
          InlineNotice(message),
          const SizedBox(height: 16),
        ],
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  UserAvatar(
                    name: profile.displayName,
                    path: profile.avatarPath,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile.displayName,
                          style: theme.textTheme.titleLarge,
                        ),
                        if (account?.email case final email?)
                          Text(
                            email,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              if (profile.bio.isNotEmpty) ...[
                const SizedBox(height: 15),
                Text(profile.bio, style: theme.textTheme.bodyLarge),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  const Chip(
                    avatar: Icon(Icons.verified_outlined, size: 17),
                    label: Text('Verified email'),
                  ),
                  if (communityCount != null)
                    ActionChip(
                      label: Text(
                        communityCount == 1
                            ? '1 community'
                            : '$communityCount communities',
                      ),
                      onPressed: () => context.go('/explore?view=joined'),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              AppButton(
                label: 'Edit profile',
                outlined: true,
                onPressed: () => context.go('/profile/edit'),
                icon: const Icon(Icons.edit_outlined, size: 18),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Appearance', style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                'Choose how Neighborly looks on this device.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final choice in ThemeMode.values)
                    ChoiceChip(
                      label: Text(switch (choice) {
                        ThemeMode.system => 'System',
                        ThemeMode.light => 'Light',
                        ThemeMode.dark => 'Dark',
                      }),
                      selected: mode == choice,
                      onSelected: _changingTheme
                          ? null
                          : (selected) {
                              if (selected) _selectTheme(choice);
                            },
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppButton(
          label: 'Your recent posts',
          outlined: true,
          icon: const Icon(Icons.article_outlined, size: 18),
          onPressed: () => context.push('/activity'),
        ),
        const SizedBox(height: 10),
        AppButton(
          label: 'Privacy settings',
          outlined: true,
          icon: const Icon(Icons.lock_outline_rounded, size: 18),
          onPressed: () => context.push('/privacy'),
        ),
        const SizedBox(height: 10),
        AppButton(
          label: 'Blocked neighbors',
          outlined: true,
          icon: const Icon(Icons.block_outlined, size: 18),
          onPressed: () => context.push('/blocked'),
        ),
        const SizedBox(height: 10),
        AppButton(
          label: 'Sign out',
          outlined: true,
          busy: _signingOut,
          onPressed: _signOut,
          icon: const Icon(Icons.logout_rounded, size: 18),
        ),
      ],
    );
  }
}
