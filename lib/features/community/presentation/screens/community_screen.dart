import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_widgets.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../messaging/presentation/widgets/open_conversation.dart';
import '../../../profile/presentation/widgets/user_avatar.dart';
import '../../domain/entities/community.dart';
import '../providers/community_providers.dart';

class CommunityScreen extends ConsumerStatefulWidget {
  const CommunityScreen({super.key, required this.id});
  final String id;

  @override
  ConsumerState<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends ConsumerState<CommunityScreen> {
  bool _running = false;
  String? _error;

  Future<void> _perform(
    Future<void> Function() action,
    String confirmation,
  ) async {
    if (_running) return;
    setState(() {
      _running = true;
      _error = null;
    });
    try {
      await action();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(confirmation)));
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Couldn’t complete that change. Check your connection and community access.',
        );
      }
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  Future<void> _setRole(CommunityMember member, MemberRole role) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          role == MemberRole.admin
              ? 'Make community admin?'
              : 'Remove admin access?',
        ),
        content: Text(
          role == MemberRole.admin
              ? '${member.name} will be able to review membership requests.'
              : '${member.name} will keep their membership. They will lose access to membership review.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    await _perform(
      () => ref
          .read(communityRepositoryProvider)
          .changeRole(widget.id, member.uid, role),
      'Role updated',
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = communityProvider(widget.id);
    return Scaffold(
      appBar: AppBar(title: const Text('Community')),
      body: ref
          .watch(provider)
          .when(
            loading: () => const LoadingView(message: 'Opening the community…'),
            error: (_, _) => ErrorState(
              title: 'Couldn’t open this community',
              message: 'Check your connection, then try again.',
              onRetry: () => ref.invalidate(provider),
            ),
            data: (community) => community == null
                ? const EmptyState(
                    icon: Icons.groups_outlined,
                    title: 'Community unavailable',
                    message: 'Return to Explore to search for a community.',
                  )
                : _details(context, community),
          ),
    );
  }

  Widget _details(BuildContext context, Community community) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final memberships = ref.watch(myMembershipsProvider);
    final member = memberships.value
        ?.where((value) => value.communityId == widget.id)
        .firstOrNull;
    final active =
        ref.watch(activeMembershipProvider)?.communityId == widget.id;
    final uid = ref.watch(accountProvider).value?.uid;

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.all(23),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.holiday_village_outlined,
                  size: 30,
                  color: colors.onPrimaryContainer,
                ),
                const SizedBox(height: 15),
                Text(
                  community.name,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  community.area,
                  style: TextStyle(color: colors.onPrimaryContainer),
                ),
              ],
            ),
          ),
        ),
        if (community.description.isNotEmpty) ...[
          const SizedBox(height: 17),
          Text(community.description, style: theme.textTheme.bodyLarge),
        ],
        const SizedBox(height: 16),
        if (_error case final message?) ...[
          InlineNotice(message),
          const SizedBox(height: 15),
        ],
        memberships.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => ErrorState(
            title: 'Couldn’t check your membership',
            message: 'Check your connection, then try again.',
            onRetry: () => ref.invalidate(myMembershipsProvider),
          ),
          data: (_) {
            if (member == null) return _joinPanel(community, uid);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (active)
                  const InlineNotice('Active neighborhood', error: false)
                else
                  AppButton(
                    label: 'Make active neighborhood',
                    icon: const Icon(Icons.swap_horiz_rounded),
                    busy: _running,
                    onPressed: () => _perform(
                      () => ref
                          .read(activeCommunityIdProvider.notifier)
                          .select(widget.id),
                      'Active neighborhood updated',
                    ),
                  ),
                const SizedBox(height: 18),
                _MemberList(
                  id: widget.id,
                  canManage: member.role == MemberRole.owner && !_running,
                  onRole: _setRole,
                ),
                if (member.canReview && uid != null) ...[
                  const SizedBox(height: 14),
                  _MembershipQueue(
                    id: widget.id,
                    disabled: _running,
                    onReview: (request, approved) => _perform(
                      () => ref
                          .read(communityRepositoryProvider)
                          .review(widget.id, request, uid, approve: approved),
                      approved ? 'Membership approved' : 'Membership declined',
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _joinPanel(Community community, String? uid) {
    final needsApproval = community.access == CommunityAccess.approval;
    Widget joinButton() => AppButton(
      label: needsApproval ? 'Request membership' : 'Join community',
      busy: _running,
      onPressed: uid == null
          ? null
          : () => _perform(
              () => ref.read(communityRepositoryProvider).join(community, uid),
              needsApproval
                  ? 'Membership requested'
                  : 'You joined the community',
            ),
    );
    if (!needsApproval) return joinButton();
    final provider = membershipRequestProvider(widget.id);
    return ref
        .watch(provider)
        .when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => ErrorState(
            title: 'Couldn’t check your request',
            message: 'Check your connection and try again.',
            onRetry: () => ref.invalidate(provider),
          ),
          data: (request) => switch (request?.status) {
            RequestStatus.pending => const InlineNotice(
              'Membership request pending',
              error: false,
            ),
            RequestStatus.approved => const InlineNotice(
              'Membership approved. Loading your access…',
              error: false,
            ),
            RequestStatus.rejected => const InlineNotice(
              'The community declined your membership request.',
              error: false,
            ),
            null => joinButton(),
          },
        );
  }
}

class _MemberList extends ConsumerWidget {
  const _MemberList({
    required this.id,
    required this.canManage,
    required this.onRole,
  });
  final String id;
  final bool canManage;
  final void Function(CommunityMember, MemberRole) onRole;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = communityMembersProvider(id);
    final uid = ref.watch(accountProvider).value?.uid;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Members', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 7),
          ref
              .watch(provider)
              .when(
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => ErrorState(
                  title: 'Couldn’t load members',
                  message: 'Check your connection, then try again.',
                  onRetry: () => ref.invalidate(provider),
                ),
                data: (members) => Column(
                  children: [
                    for (final member in members)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        onTap: member.uid == uid
                            ? null
                            : () => openConversation(
                                context,
                                ref,
                                id,
                                member.uid,
                              ),
                        leading: UserAvatar(name: member.name, size: 38),
                        title: Text(member.name),
                        subtitle: Text(switch (member.role) {
                          MemberRole.owner => 'Owner',
                          MemberRole.admin => 'Admin',
                          MemberRole.member => 'Member',
                        }),
                        trailing: canManage && member.role != MemberRole.owner
                            ? PopupMenuButton<MemberRole>(
                                tooltip: 'Manage role for ${member.name}',
                                onSelected: (role) => onRole(member, role),
                                itemBuilder: (_) =>
                                    member.role == MemberRole.member
                                    ? const [
                                        PopupMenuItem(
                                          value: MemberRole.admin,
                                          child: Text('Make admin'),
                                        ),
                                      ]
                                    : const [
                                        PopupMenuItem(
                                          value: MemberRole.member,
                                          child: Text('Remove admin access'),
                                        ),
                                      ],
                              )
                            : member.uid == uid
                            ? null
                            : const Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: 20,
                              ),
                      ),
                    if (members.length == 100)
                      const Text('Showing the first 100 members.'),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _MembershipQueue extends ConsumerWidget {
  const _MembershipQueue({
    required this.id,
    required this.disabled,
    required this.onReview,
  });
  final String id;
  final bool disabled;
  final void Function(MembershipRequest, bool) onReview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = pendingMembershipsProvider(id);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Membership requests',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          ref
              .watch(provider)
              .when(
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => ErrorState(
                  title: 'Couldn’t open membership requests',
                  message: 'Check your connection, then try again.',
                  onRetry: () => ref.invalidate(provider),
                ),
                data: (requests) => requests.isEmpty
                    ? const Text('No pending requests.')
                    : Column(
                        children: [
                          for (final request in requests)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 7),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    request.name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                  Wrap(
                                    spacing: 10,
                                    children: [
                                      TextButton(
                                        onPressed: disabled
                                            ? null
                                            : () => onReview(request, false),
                                        child: const Text('Decline'),
                                      ),
                                      FilledButton.tonal(
                                        onPressed: disabled
                                            ? null
                                            : () => onReview(request, true),
                                        child: const Text('Approve'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
              ),
        ],
      ),
    );
  }
}
