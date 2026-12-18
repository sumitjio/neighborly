import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/media/jpeg_photo.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../community/presentation/providers/community_providers.dart';
import '../../domain/entities/community_post.dart';
import '../providers/feed_providers.dart';

class ComposePostScreen extends ConsumerStatefulWidget {
  const ComposePostScreen({super.key, this.announcement = false});
  final bool announcement;

  @override
  ConsumerState<ComposePostScreen> createState() => _ComposePostScreenState();
}

class _ComposePostScreenState extends ConsumerState<ComposePostScreen> {
  final _message = TextEditingController();
  late PostCategory _category = widget.announcement
      ? PostCategory.announcement
      : PostCategory.update;
  Uint8List? _photo;
  String? _error;
  bool _picking = false;
  bool _posting = false;
  bool get _busy => _picking || _posting;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    if (_busy) return;
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (photo == null) return;
      if (await photo.length() > 12 * 1024 * 1024) {
        throw const FormatException('Choose a photo smaller than 12 MB.');
      }
      final bytes = await compute(
        (data) => jpegPhoto(data, maxDimension: 1280),
        await photo.readAsBytes(),
      );
      if (mounted) setState(() => _photo = bytes);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Couldn’t open that photo. Try another one.');
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _publish(String communityId) async {
    final uid = ref.read(accountProvider).value?.uid;
    if (uid == null || _busy) return;
    final message = _message.text.trim();
    if (message.isEmpty && _photo == null) {
      setState(() => _error = 'Write something or attach a photo.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _posting = true;
      _error = null;
    });
    try {
      final id = await ref
          .read(feedRepositoryProvider)
          .create(
            communityId: communityId,
            uid: uid,
            category: _category,
            text: message,
            photo: _photo,
          );
      if (mounted) context.pushReplacement('/posts/$id');
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Couldn’t publish your post. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final member = ref.watch(activeMembershipProvider);
    final community = member == null
        ? null
        : ref.watch(communityProvider(member.communityId)).value;
    return Scaffold(
      appBar: AppBar(title: const Text('New post')),
      body: member == null
          ? EmptyState(
              icon: Icons.groups_outlined,
              title: 'Join a neighborhood to post',
              message: 'Find a community in Explore first.',
              action: AppButton(
                label: 'Explore communities',
                onPressed: () => context.go('/explore'),
              ),
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 660),
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    if (community != null)
                      Text(
                        'Posting to ${community.name}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    const SizedBox(height: 16),
                    if (_error case final message?) ...[
                      InlineNotice(message),
                      const SizedBox(height: 14),
                    ],
                    DropdownButtonFormField<PostCategory>(
                      initialValue: _category,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: [
                        for (final category in PostCategory.values)
                          DropdownMenuItem(
                            value: category,
                            child: Text(category.label),
                          ),
                      ],
                      onChanged: _busy
                          ? null
                          : (value) {
                              if (value != null) {
                                setState(() => _category = value);
                              }
                            },
                    ),
                    const SizedBox(height: 15),
                    AppTextField(
                      controller: _message,
                      label: 'What would you like to share?',
                      maxLength: 2000,
                      maxLines: 6,
                      enabled: !_busy,
                      keyboardType: TextInputType.multiline,
                    ),
                    if (_photo case final bytes?) ...[
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.memory(
                          bytes,
                          height: 200,
                          fit: BoxFit.contain,
                          semanticLabel: 'Photo preview',
                        ),
                      ),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => setState(() => _photo = null),
                        child: const Text('Remove photo'),
                      ),
                    ],
                    const SizedBox(height: 12),
                    AppButton(
                      label: _photo == null ? 'Attach photo' : 'Change photo',
                      outlined: true,
                      busy: _picking,
                      onPressed: _busy ? null : _pick,
                      icon: const Icon(
                        Icons.add_photo_alternate_outlined,
                        size: 20,
                      ),
                    ),
                    const SizedBox(height: 12),
                    AppButton(
                      label: 'Publish post',
                      busy: _posting,
                      onPressed: _busy
                          ? null
                          : () => _publish(member.communityId),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
