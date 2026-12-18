import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/app_widgets.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../profile/presentation/widgets/user_avatar.dart';
import '../providers/chat_providers.dart';

class MessagesScreen extends ConsumerWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(accountProvider).value?.uid;
    final theme = Theme.of(context);
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 15),
            child: Text('Messages', style: theme.textTheme.headlineLarge),
          ),
        ),
        ref
            .watch(conversationsProvider)
            .when(
              loading: () => const SliverToBoxAdapter(
                child: LoadingView(message: 'Opening conversations…'),
              ),
              error: (_, _) => SliverToBoxAdapter(
                child: ErrorState(
                  title: 'Couldn’t load messages',
                  message: 'Check your connection, then try again.',
                  onRetry: () => ref.invalidate(conversationsProvider),
                ),
              ),
              data: (chats) {
                if (uid == null || chats.isEmpty) {
                  return SliverToBoxAdapter(
                    child: EmptyState(
                      icon: Icons.forum_outlined,
                      title: 'Start a conversation',
                      message: 'Choose a neighbor from your community or a local listing.',
                      action: AppButton(
                        label: 'Explore communities',
                        onPressed: () => context.go('/explore'),
                      ),
                    ),
                  );
                }
                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 22),
                  sliver: SliverList.builder(
                    itemCount: chats.length,
                    itemBuilder: (_, index) {
                      final chat = chats[index];
                      final name = chat.names[chat.peer(uid)] ?? 'Neighbor';
                      final count = chat.unread[uid] ?? 0;
                      return Padding(
                        key: ValueKey(chat.id),
                        padding: const EdgeInsets.only(bottom: 9),
                        child: AppCard(
                          padding: EdgeInsets.zero,
                          child: Material(
                            type: MaterialType.transparency,
                            child: ListTile(
                              onTap: () =>
                                  context.push('/messages/chat/${chat.id}'),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 17,
                                vertical: 6,
                              ),
                              leading: UserAvatar(name: name, size: 45),
                              title: Text(
                                name,
                                style: theme.textTheme.titleMedium,
                              ),
                              subtitle: Text(
                                chat.preview.isEmpty
                                    ? 'No messages yet'
                                    : chat.preview,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: count == 0
                                  ? null
                                  : Badge(
                                      label: Text(
                                        count > 99 ? '99+' : '$count',
                                      ),
                                      child: const Icon(Icons.forum_outlined),
                                    ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
      ],
    );
  }
}
