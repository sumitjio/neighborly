import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/app_widgets.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../community/presentation/providers/community_providers.dart';
import '../../../profile/presentation/widgets/user_avatar.dart';
import '../../domain/entities/community_post.dart';
import '../providers/feed_providers.dart';
import '../widgets/post_card.dart';

enum _PostAction { report, delete }

class PostScreen extends ConsumerStatefulWidget {
  const PostScreen({super.key, required this.id});
  final String id;

  @override
  ConsumerState<PostScreen> createState() => _PostScreenState();
}

class _PostScreenState extends ConsumerState<PostScreen> {
  final _comment = TextEditingController();
  final _focus = FocusNode();
  PostComment? _replyingTo;
  bool _sending = false;
  bool _moderating = false;
  String? _error;

  @override
  void dispose() {
    _focus.dispose();
    _comment.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final uid = ref.read(accountProvider).value?.uid;
    final message = _comment.text.trim();
    if (uid == null || _sending || message.isEmpty) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref
          .read(feedRepositoryProvider)
          .comment(widget.id, uid, message, parentId: _replyingTo?.id);
      if (mounted) {
        _comment.clear();
        _focus.unfocus();
        setState(() => _replyingTo = null);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Couldn’t send your comment. Try again.');
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _moderate(_PostAction action, String uid) async {
    if (_moderating) return;
    final String? reason;
    if (action == _PostAction.delete) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Delete this post?'),
          content: const Text(
            'The post and its discussion will be removed from the community.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      reason = null;
    } else {
      reason = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Why are you reporting this post?'),
          children: [
            for (final (value, label) in const [
              ('spam', 'Spam'),
              ('harassment', 'Harassment'),
              ('unsafe', 'Unsafe content'),
              ('other', 'Something else'),
            ])
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, value),
                child: Text(label),
              ),
          ],
        ),
      );
      if (reason == null) return;
    }
    if (!mounted) return;
    setState(() {
      _moderating = true;
      _error = null;
    });
    try {
      final repository = ref.read(feedRepositoryProvider);
      if (action == _PostAction.delete) {
        await repository.delete(widget.id);
        if (mounted) context.go('/');
      } else {
        await repository.report(widget.id, uid, reason!);
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Report submitted.')));
        }
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Couldn’t finish that action. Check your access and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _moderating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = postProvider(widget.id);
    return Scaffold(
      appBar: AppBar(title: const Text('Discussion')),
      body: ref
          .watch(provider)
          .when(
            loading: () =>
                const LoadingView(message: 'Opening the discussion…'),
            error: (_, _) => ErrorState(
              title: 'Couldn’t open this post',
              message: 'It may have been removed or your community access may have changed.',
              onRetry: () => ref.invalidate(provider),
              secondary: TextButton(
                onPressed: () => context.go('/'),
                child: const Text('Return home'),
              ),
            ),
            data: (post) => post == null
                ? EmptyState(
                    icon: Icons.chat_outlined,
                    title: 'Post unavailable',
                    message: 'Return home to see your neighborhood feed.',
                    action: AppButton(
                      label: 'Return home',
                      onPressed: () => context.go('/'),
                    ),
                  )
                : _thread(post),
          ),
    );
  }

  Widget _thread(CommunityPost post) {
    final uid = ref.watch(accountProvider).value?.uid;
    final access = ref
        .watch(myMembershipsProvider)
        .value
        ?.where((membership) => membership.communityId == post.communityId)
        .firstOrNull;
    final author = uid == post.authorId;
    final canDelete = author || access?.canReview == true;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 34),
          children: [
            PostCard(
              post: post,
              menu: uid == null
                  ? null
                  : PopupMenuButton<_PostAction>(
                      tooltip: 'Post options',
                      enabled: !_moderating,
                      onSelected: (action) => _moderate(action, uid),
                      itemBuilder: (_) => [
                        if (!author)
                          const PopupMenuItem(
                            value: _PostAction.report,
                            child: Text('Report post'),
                          ),
                        if (canDelete)
                          const PopupMenuItem(
                            value: _PostAction.delete,
                            child: Text('Delete post'),
                          ),
                      ],
                    ),
            ),
            const SizedBox(height: 18),
            Text('Comments', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            if (_error case final message?) ...[
              InlineNotice(message),
              const SizedBox(height: 12),
            ],
            if (_replyingTo case final parent?)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Replying to ${parent.author}'),
                trailing: IconButton(
                  tooltip: 'Cancel reply',
                  onPressed: _sending
                      ? null
                      : () => setState(() => _replyingTo = null),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            TextField(
              controller: _comment,
              enabled: !_sending,
              focusNode: _focus,
              maxLines: 3,
              maxLength: 600,
              decoration: InputDecoration(
                labelText: _replyingTo == null
                    ? 'Add a comment'
                    : 'Write a reply',
              ),
            ),
            AppButton(
              label: _replyingTo == null ? 'Send comment' : 'Send reply',
              busy: _sending,
              onPressed: _send,
            ),
            const SizedBox(height: 18),
            _Comments(
              postId: post.id,
              onReply: (comment) {
                if (_sending) return;
                setState(() => _replyingTo = comment);
                _focus.requestFocus();
                final field = _focus.context;
                if (field != null) {
                  Scrollable.ensureVisible(
                    field,
                    duration: const Duration(milliseconds: 180),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Comments extends ConsumerWidget {
  const _Comments({required this.postId, this.parentId, this.onReply});
  final String postId;
  final String? parentId;
  final ValueChanged<PostComment>? onReply;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = postCommentsProvider((post: postId, parent: parentId));
    return ref
        .watch(provider)
        .when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => TextButton.icon(
            onPressed: () => ref.invalidate(provider),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Retry loading comments'),
          ),
          data: (comments) => comments.isEmpty
              ? Text(parentId == null ? 'No comments yet.' : 'No replies yet.')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final comment in comments)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: AppCard(
                          padding: const EdgeInsets.all(13),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  UserAvatar(name: comment.author, size: 34),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Text(
                                      comment.author,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall,
                                    ),
                                  ),
                                  if (comment.createdAt case final date?)
                                    Text(
                                      MaterialLocalizations.of(context)
                                          .formatShortDate(date),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                ],
                              ),
                              const SizedBox(height: 9),
                              Text(comment.message),
                              if (onReply case final reply?) ...[
                                TextButton(
                                  onPressed: () => reply(comment),
                                  child: const Text('Reply'),
                                ),
                                ExpansionTile(
                                  title: const Text('Replies'),
                                  tilePadding: EdgeInsets.zero,
                                  children: [
                                    _Comments(
                                      postId: postId,
                                      parentId: comment.id,
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    if (comments.length == 40)
                      const Text(
                        'Showing the first 40 messages in this thread.',
                      ),
                  ],
                ),
        );
  }
}
