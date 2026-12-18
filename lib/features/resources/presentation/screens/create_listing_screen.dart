import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/media/jpeg_photo.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../community/presentation/providers/community_providers.dart';
import '../../domain/entities/neighbor_listing.dart';
import '../providers/resource_providers.dart';

class CreateListingScreen extends ConsumerStatefulWidget {
  const CreateListingScreen({super.key, required this.kind});
  final ListingKind kind;

  @override
  ConsumerState<CreateListingScreen> createState() =>
      _CreateListingScreenState();
}

class _CreateListingScreenState extends ConsumerState<CreateListingScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  late String _category = widget.kind.categories.first;
  String? _error;
  Uint8List? _photo;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _perform(Future<void> Function() operation) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await operation();
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              _error = 'Couldn’t finish. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _choose() => _perform(() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
    );
    if (file == null) return;
    if (await file.length() > 12 * 1024 * 1024) {
      throw const FormatException('Choose a photo smaller than 12 MB.');
    }
    final bytes = await compute(
      (raw) => jpegPhoto(raw, maxDimension: 1280),
      await file.readAsBytes(),
    );
    if (mounted) setState(() => _photo = bytes);
  });

  Future<void> _publish(String community) async {
    final uid = ref.read(accountProvider).value?.uid;
    if (uid == null || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await _perform(() async {
      final id = await ref
          .read(resourceRepositoryProvider)
          .create(
            kind: widget.kind,
            community: community,
            uid: uid,
            title: _title.text.trim(),
            description: _description.text.trim(),
            category: _category,
            photo: _photo,
          );
      if (mounted) {
        context.pushReplacement('/resources/${widget.kind.name}/$id');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final active = ref.watch(activeMembershipProvider);
    return Scaffold(
      appBar: AppBar(title: Text(widget.kind.createLabel)),
      body: active == null
          ? EmptyState(
              icon: Icons.groups_outlined,
              title: 'Join a neighborhood first',
              message: 'Choose a community to share your listing.',
              action: AppButton(
                label: 'Explore communities',
                onPressed: () => context.go('/explore'),
              ),
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 650),
                child: Form(
                  key: _form,
                  child: ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      if (_error case final message?) ...[
                        InlineNotice(message),
                        const SizedBox(height: 12),
                      ],
                      AppTextField(
                        controller: _title,
                        label: 'Title',
                        maxLength: 90,
                        enabled: !_busy,
                        textInputAction: TextInputAction.next,
                        validator: (value) => (value ?? '').trim().length < 3
                            ? 'Enter a title of at least 3 characters.'
                            : null,
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: _category,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                        ),
                        items: widget.kind.categories
                            .map(
                              (value) => DropdownMenuItem(
                                value: value,
                                child: Text(value),
                              ),
                            )
                            .toList(),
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
                        controller: _description,
                        label: 'Description',
                        maxLength: 1500,
                        maxLines: 5,
                        enabled: !_busy,
                        keyboardType: TextInputType.multiline,
                        validator: (value) => (value ?? '').trim().length < 8
                            ? 'Add a description of at least 8 characters.'
                            : null,
                      ),
                      if (_photo case final bytes?) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.memory(
                            bytes,
                            fit: BoxFit.contain,
                            height: 170,
                            semanticLabel: 'Listing photo preview',
                          ),
                        ),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => setState(() => _photo = null),
                          child: const Text('Remove photo'),
                        ),
                      ],
                      const SizedBox(height: 10),
                      AppButton(
                        label: _photo == null ? 'Attach photo' : 'Change photo',
                        outlined: true,
                        icon: const Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 20,
                        ),
                        onPressed: _busy ? null : _choose,
                      ),
                      const SizedBox(height: 12),
                      AppButton(
                        label: 'Publish listing',
                        busy: _busy,
                        onPressed: () => _publish(active.communityId),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
