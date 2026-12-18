import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/app_widgets.dart';
import '../../domain/entities/community_post.dart';
import '../providers/feed_providers.dart';
import 'post_card.dart';

class CommunityFeed extends ConsumerStatefulWidget {
  const CommunityFeed({super.key, required this.communityId});
  final String communityId;

  @override
  ConsumerState<CommunityFeed> createState() => _CommunityFeedState();
}

class _CommunityFeedState extends ConsumerState<CommunityFeed> {
  PostCategory? _category;
  int _limit = 20;

  void _filter(PostCategory? category) => setState(() {
    _category = category;
    _limit = 20;
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = communityFeedProvider((
      communityId: widget.communityId,
      category: _category,
      limit: _limit,
    ));
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
      sliver: SliverMainAxisGroup(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Neighborhood feed', style: theme.textTheme.headlineSmall),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 7,
                  runSpacing: 4,
                  children: [
                    ChoiceChip(
                      label: const Text('All posts'),
                      selected: _category == null,
                      onSelected: (_) => _filter(null),
                    ),
                    for (final category in PostCategory.values)
                      ChoiceChip(
                        label: Text(category.label),
                        selected: _category == category,
                        onSelected: (_) => _filter(category),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
          ref
              .watch(provider)
              .when(
                loading: () => const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 25),
                    child: LoadingView(message: 'Loading your feed…'),
                  ),
                ),
                error: (_, _) => SliverToBoxAdapter(
                  child: ErrorState(
                    title: 'Couldn’t open your feed',
                    message: 'Check your connection and community access, then try again.',
                    onRetry: () => ref.invalidate(provider),
                  ),
                ),
                data: (posts) => posts.isEmpty
                    ? SliverToBoxAdapter(
                        child: EmptyState(
                          icon: Icons.chat_outlined,
                          title: _category == null
                              ? 'Start the conversation'
                              : 'No posts in this category',
                          message: 'Share something with your neighborhood.',
                          action: AppButton(
                            label: 'Write a post',
                            onPressed: () => context.push(
                              _category == PostCategory.announcement
                                  ? '/compose?category=announcement'
                                  : '/compose',
                            ),
                          ),
                        ),
                      )
                    : SliverList.builder(
                        itemCount:
                            posts.length + (posts.length < _limit ? 0 : 1),
                        itemBuilder: (context, index) {
                          if (index == posts.length) {
                            return _limit == 100
                                ? const Center(
                                    child: Text(
                                      'Showing the 100 most recent posts.',
                                    ),
                                  )
                                : TextButton(
                                    onPressed: () =>
                                        setState(() => _limit += 20),
                                    child: const Text('Load older posts'),
                                  );
                          }
                          final post = posts[index];
                          return Padding(
                            key: ValueKey(post.id),
                            padding: const EdgeInsets.only(bottom: 12),
                            child: PostCard(
                              post: post,
                              onDiscussion: () =>
                                  context.push('/posts/${post.id}'),
                            ),
                          );
                        },
                      ),
              ),
        ],
      ),
    );
  }
}
