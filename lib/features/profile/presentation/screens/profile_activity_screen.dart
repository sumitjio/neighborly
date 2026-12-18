import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/app_widgets.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../community/presentation/providers/community_providers.dart';
import '../../../feed/presentation/providers/feed_providers.dart';
import '../../../feed/presentation/widgets/post_card.dart';

class ProfileActivityScreen extends ConsumerWidget {
  const ProfileActivityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(accountProvider).value?.uid;
    final membership = ref.watch(activeMembershipProvider);
    final community = membership == null
        ? null
        : ref.watch(communityProvider(membership.communityId)).value;
    final activity = uid == null || membership == null
        ? null
        : authoredPostsProvider((community: membership.communityId, uid: uid));
    return Scaffold(
      appBar: AppBar(title: const Text('Your posts')),
      body: activity == null
          ? EmptyState(
              icon: Icons.article_outlined,
              title: 'Join a community to view your posts',
              message: 'Your posts are listed by active neighborhood.',
              action: AppButton(
                label: 'Explore communities',
                onPressed: () => context.go('/explore'),
              ),
            )
          : ref
                .watch(activity)
                .when(
                  loading: () =>
                      const LoadingView(message: 'Loading your posts…'),
                  error: (_, _) => ErrorState(
                    title: 'Couldn’t load your posts',
                    message: 'Check your connection and community access.',
                    onRetry: () => ref.invalidate(activity),
                  ),
                  data: (posts) => posts.isEmpty
                      ? const EmptyState(
                          icon: Icons.article_outlined,
                          title: 'No recent posts here',
                          message: 'Posts you publish in your active community will appear here.',
                        )
                      : Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 720),
                            child: ListView.builder(
                              padding: const EdgeInsets.all(20),
                              itemCount: posts.length + 1,
                              itemBuilder: (_, index) {
                                if (index == 0) {
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Text(
                                      community?.name ?? 'Active neighborhood',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge,
                                    ),
                                  );
                                }
                                final post = posts[index - 1];
                                return Padding(
                                  key: ValueKey(post.id),
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: PostCard(
                                    post: post,
                                    onDiscussion: () =>
                                        context.push('/posts/${post.id}'),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                ),
    );
  }
}
