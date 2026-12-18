import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/media/jpeg_photo.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/conversation.dart';
import '../providers/chat_providers.dart';

enum _ChatAction { block, unblock, report }

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.id});
  final String id;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen>
    with WidgetsBindingObserver {
  final _text = TextEditingController();
  bool _sending = false;
  bool _reading = false;
  int _limit = 30;
  String? _error;
  Uint8List? _photo;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _text.dispose();
    super.dispose();
  }

  Future<void> _markRead(String uid, String lastVisibleMessage) async {
    if (!mounted ||
        _reading ||
        ModalRoute.of(context)?.isCurrent != true ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    _reading = true;
    try {
      await ref
          .read(chatRepositoryProvider)
          .markRead(widget.id, uid, lastVisibleMessage);
    } catch (_) {
      // The unread count stays intact if the connection drops.
    } finally {
      _reading = false;
    }
  }

  Future<void> _send(String uid) async {
    final text = _text.text.trim();
    if (_sending || (text.isEmpty && _photo == null)) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref.read(chatRepositoryProvider).send(widget.id, uid, text, _photo);
      if (mounted) {
        _text.clear();
        setState(() => _photo = null);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Couldn’t send this message. Check your connection and conversation access.',
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _pick() async {
    if (_sending) return;
    setState(() => _sending = true);
    try {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1500,
        maxHeight: 1500,
      );
      if (photo == null) return;
      if (await photo.length() > 12 * 1024 * 1024) {
        throw const FormatException('Choose a photo smaller than 12 MB.');
      }
      final bytes = await compute(
        (raw) => jpegPhoto(raw, maxDimension: 1280),
        await photo.readAsBytes(),
      );
      if (mounted) setState(() => _photo = bytes);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Couldn’t open the photo.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _action(
    _ChatAction action,
    String uid,
    String peer,
    String name,
  ) async {
    final repo = ref.read(chatRepositoryProvider);
    try {
      if (action == _ChatAction.report) {
        final reason = await showDialog<String>(
          context: context,
          builder: (context) => SimpleDialog(
            title: const Text('Report conversation'),
            children: [
              for (final (reason, label) in const [
                ('spam', 'Spam'),
                ('harassment', 'Harassment'),
                ('unsafe', 'Unsafe content'),
                ('other', 'Other'),
              ])
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, reason),
                  child: Text(label),
                ),
            ],
          ),
        );
        if (reason == null || !mounted) return;
        await repo.report(widget.id, uid, reason);
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Report submitted.')));
        }
        return;
      }
      final block = action == _ChatAction.block;
      if (block) {
        final yes = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('Block $name?'),
            content: const Text(
              'You and this neighbor will be unable to send each other new messages.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Block'),
              ),
            ],
          ),
        );
        if (yes != true || !mounted) return;
      }
      await repo.setBlocked(uid, peer, name, block);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Couldn’t update this conversation.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final conversation = conversationProvider(widget.id);
    final uid = ref.watch(accountProvider).value?.uid;
    return ref
        .watch(conversation)
        .when(
          loading: () => const Scaffold(
            body: LoadingView(message: 'Opening conversation…'),
          ),
          error: (_, _) => Scaffold(
            appBar: AppBar(title: const Text('Messages')),
            body: ErrorState(
              title: 'Conversation unavailable',
              message: 'Check your connection and access, then try again.',
              onRetry: () => ref.invalidate(conversation),
            ),
          ),
          data: (chat) {
            if (chat == null ||
                uid == null ||
                !chat.participants.contains(uid)) {
              return const Scaffold(
                body: EmptyState(
                  icon: Icons.forum_outlined,
                  title: 'Conversation unavailable',
                  message: 'Return to your messages.',
                ),
              );
            }
            return _chat(chat, uid);
          },
        );
  }

  Widget _chat(Conversation chat, String uid) {
    final peer = chat.peer(uid);
    final name = chat.names[peer] ?? 'Neighbor';
    final blocked =
        ref
            .watch(blockedNeighborsProvider)
            .value
            ?.any((member) => member.uid == peer) ??
        false;
    final provider = messagesProvider((id: widget.id, limit: _limit));
    final messages = ref.watch(provider);
    final newest = messages.value?.firstOrNull;
    if ((chat.unread[uid] ?? 0) > 0 &&
        newest != null &&
        newest.id == chat.lastMessageId) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _markRead(uid, newest.id),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(name),
        actions: [
          PopupMenuButton<_ChatAction>(
            tooltip: 'Conversation options',
            onSelected: (action) => _action(action, uid, peer, name),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: blocked ? _ChatAction.unblock : _ChatAction.block,
                child: Text(blocked ? 'Unblock neighbor' : 'Block neighbor'),
              ),
              const PopupMenuItem(
                value: _ChatAction.report,
                child: Text('Report conversation'),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              children: [
                Expanded(
                  child: messages.when(
                    loading: () =>
                        const LoadingView(message: 'Loading messages…'),
                    error: (_, _) => ErrorState(
                      title: 'Couldn’t load messages',
                      message: 'Check your connection and try again.',
                      onRetry: () => ref.invalidate(provider),
                    ),
                    data: (messages) => messages.isEmpty
                        ? const EmptyState(
                            icon: Icons.chat_bubble_outline,
                            title: 'Say hello',
                            message: 'This conversation is private to both participants.',
                          )
                        : ListView.builder(
                            reverse: true,
                            padding: const EdgeInsets.all(18),
                            itemCount:
                                messages.length +
                                (messages.length == _limit && _limit < 100
                                    ? 1
                                    : 0),
                            itemBuilder: (_, index) {
                              if (index == messages.length) {
                                return TextButton(
                                  onPressed: () => setState(
                                    () => _limit = (_limit + 30).clamp(30, 100),
                                  ),
                                  child: const Text('Load older messages'),
                                );
                              }
                              final message = messages[index];
                              final seen = chat.readAt[peer];
                              final sent = message.createdAt;
                              return _MessageBubble(
                                key: ValueKey(message.id),
                                message: message,
                                mine: message.sender == uid,
                                seen:
                                    seen != null &&
                                    sent != null &&
                                    !seen.isBefore(sent),
                              );
                            },
                          ),
                  ),
                ),
                if (_error case final message?)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: InlineNotice(message),
                  ),
                if (blocked)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: InlineNotice(
                      'You blocked this neighbor.',
                      error: false,
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                    child: Column(
                      children: [
                        if (_photo case final bytes?)
                          Row(
                            children: [
                              Image.memory(
                                bytes,
                                width: 70,
                                height: 60,
                                fit: BoxFit.cover,
                                semanticLabel: 'Message photo preview',
                              ),
                              TextButton(
                                onPressed: _sending
                                    ? null
                                    : () => setState(() => _photo = null),
                                child: const Text('Remove photo'),
                              ),
                            ],
                          ),
                        Row(
                          children: [
                            IconButton(
                              tooltip: 'Attach photo',
                              onPressed: _sending ? null : _pick,
                              icon: const Icon(
                                Icons.add_photo_alternate_outlined,
                              ),
                            ),
                            Expanded(
                              child: TextField(
                                controller: _text,
                                enabled: !_sending,
                                maxLines: 3,
                                minLines: 1,
                                maxLength: 2000,
                                decoration: const InputDecoration(
                                  labelText: 'Write a message',
                                  counterText: '',
                                ),
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _send(uid),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Send message',
                              onPressed: _sending ? null : () => _send(uid),
                              icon: const Icon(Icons.send_rounded),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MessageBubble extends ConsumerWidget {
  const _MessageBubble({
    super.key,
    required this.message,
    required this.mine,
    required this.seen,
  });
  final ChatMessage message;
  final bool mine;
  final bool seen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final date = message.createdAt;
    final path = message.imagePath;
    final photo = path == null ? null : ref.watch(chatImageProvider(path));
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width < 500 ? 238 : 420,
        ),
        decoration: BoxDecoration(
          color: mine ? colors.primaryContainer : colors.surface,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (photo != null)
              photo.when(
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => TextButton(
                  onPressed: () => ref.invalidate(chatImageProvider(path!)),
                  child: const Text('Retry photo'),
                ),
                data: (image) => image == null
                    ? const Text('Photo unavailable')
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.memory(
                          image,
                          fit: BoxFit.contain,
                          height: 180,
                          semanticLabel: 'Message photo',
                        ),
                      ),
              ),
            if (message.text.isNotEmpty) Text(message.text),
            const SizedBox(height: 5),
            Text(
              date == null
                  ? 'Sending…'
                  : '${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(date))}${mine && seen ? ' · Read' : ''}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
