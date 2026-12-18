import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_widgets.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../profile/presentation/widgets/user_avatar.dart';
import '../../domain/entities/community_post.dart';
import '../providers/feed_providers.dart';

class PostCard extends ConsumerStatefulWidget {
  const PostCard({super.key, required this.post, this.onDiscussion, this.menu});
  final CommunityPost post;
  final VoidCallback? onDiscussion;
  final Widget? menu;

  @override
  ConsumerState<PostCard> createState() => _PostCardState();
}

class _PostCardState extends ConsumerState<PostCard> {
  bool _liking = false;

  Future<void> _toggle() async {
    final uid = ref.read(accountProvider).value?.uid;
    if (uid == null || _liking) return;
    setState(() => _liking = true);
    try {
      await ref.read(feedRepositoryProvider).toggleLike(widget.post.id, uid);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Couldn’t update your like. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _liking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final theme = Theme.of(context);
    final like = ref.watch(myLikeProvider(post.id));
    final liked = like.value == true;
    final date = post.createdAt;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              UserAvatar(name: post.author, size: 43),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(post.author, style: theme.textTheme.titleMedium),
                    Text(
                      date == null
                          ? 'Sending…'
                          : MaterialLocalizations.of(context)
                                .formatMediumDate(date),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              ?widget.menu,
            ],
          ),
          const SizedBox(height: 14),
          Text(
            post.category.label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
          if (post.text.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              post.text,
              style: theme.textTheme.bodyLarge,
              maxLines: widget.onDiscussion == null ? null : 8,
              overflow: widget.onDiscussion == null
                  ? null
                  : TextOverflow.ellipsis,
            ),
          ],
          if (post.imagePath case final path?) ...[
            const SizedBox(height: 13),
            _PostPhoto(path: path),
          ],
          const SizedBox(height: 11),
          Wrap(
            spacing: 10,
            children: [
              TextButton.icon(
                onPressed: _liking || like.value == null ? null : _toggle,
                icon: Icon(
                  liked
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  size: 20,
                ),
                label: Text('${liked ? 'Unlike' : 'Like'} · ${post.likes}'),
              ),
              if (widget.onDiscussion case final open?)
                TextButton.icon(
                  onPressed: open,
                  icon: const Icon(Icons.mode_comment_outlined, size: 18),
                  label: const Text('Discussion'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PostPhoto extends ConsumerWidget {
  const _PostPhoto({required this.path});
  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = postPhotoProvider(path);
    return ref
        .watch(provider)
        .when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => TextButton.icon(
            onPressed: () => ref.invalidate(provider),
            icon: const Icon(Icons.broken_image_outlined),
            label: const Text('Retry photo'),
          ),
          data: (bytes) => bytes == null
              ? const Text('Photo unavailable')
              : ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxHeight: 380,
                      minWidth: double.infinity,
                    ),
                    child: Image.memory(
                      bytes,
                      fit: BoxFit.contain,
                      semanticLabel: 'Photo attached to the post',
                    ),
                  ),
                ),
        );
  }
}
