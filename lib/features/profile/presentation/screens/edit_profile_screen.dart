import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/media/jpeg_photo.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../auth/domain/entities/account.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/presentation/widgets/auth_feedback.dart';
import '../../../auth/presentation/widgets/auth_frame.dart';
import '../../domain/entities/user_profile.dart';
import '../providers/profile_providers.dart';
import '../widgets/user_avatar.dart';

class EditProfileScreen extends ConsumerWidget {
  const EditProfileScreen({super.key, required this.setup});
  final bool setup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(accountProvider).value;
    if (account == null) {
      return const Scaffold(
        body: LoadingView(message: 'Opening your account…'),
      );
    }
    if (setup) return AuthFrame(child: _ProfileForm(account: account));
    final profile = ref.watch(profileProvider(account.uid)).value;
    if (profile == null) {
      return const Scaffold(
        body: LoadingView(message: 'Opening your profile…'),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 550),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 36),
            children: [_ProfileForm(account: account, profile: profile)],
          ),
        ),
      ),
    );
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({required this.account, this.profile});
  final Account account;
  final UserProfile? profile;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  final _key = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.profile?.displayName ?? widget.account.suggestedName,
  );
  late final _bio = TextEditingController(text: widget.profile?.bio);
  Uint8List? _photo;
  bool _removePhoto = false;
  bool _picking = false;
  bool _saving = false;
  bool _signingOut = false;
  String? _error;

  bool get _busy => _picking || _saving || _signingOut;

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 90,
      );
      if (file == null) return;
      if (await file.length() > 12 * 1024 * 1024) {
        throw const FormatException('The selected photo is too large.');
      }
      final encoded = await compute(
        (bytes) => jpegPhoto(bytes, maxDimension: 640),
        await file.readAsBytes(),
      );
      if (!mounted) return;
      setState(() {
        _photo = encoded;
        _removePhoto = false;
      });
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'The photo could not be opened. Try another photo.',
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _save() async {
    if (_busy || !_key.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(profileRepositoryProvider)
          .save(
            uid: widget.account.uid,
            displayName: _name.text.trim(),
            bio: _bio.text.trim(),
            avatar: _photo,
            removeAvatar: _removePhoto,
          );
      if (!mounted || widget.profile == null) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Profile saved')));
      context.go('/profile');
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Your profile could not be saved. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _signOut() async {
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
    final setup = widget.profile == null;
    final theme = Theme.of(context);
    final currentPath = _removePhoto ? null : widget.profile?.avatarPath;
    return Form(
      key: _key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (setup) ...[
            Text('Set up your profile', style: theme.textTheme.headlineLarge),
            const SizedBox(height: 8),
            Text(
              'Add a name and, if you like, a photo and a short bio.',
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 22),
          ],
          Center(
            child: ValueListenableBuilder(
              valueListenable: _name,
              builder: (context, name, child) => UserAvatar(
                name: name.text,
                path: currentPath,
                preview: _photo,
                size: 88,
              ),
            ),
          ),
          const SizedBox(height: 9),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              TextButton.icon(
                onPressed: _busy ? null : _pickPhoto,
                icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                label: Text(_picking ? 'Opening photos…' : 'Choose photo'),
              ),
              if (_photo != null || currentPath != null)
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                          _photo = null;
                          _removePhoto = true;
                        }),
                  child: const Text('Remove photo'),
                ),
            ],
          ),
          const SizedBox(height: 18),
          if (_error case final message?) ...[
            InlineNotice(message),
            const SizedBox(height: 16),
          ],
          AppTextField(
            controller: _name,
            label: 'Display name',
            autofillHints: const [AutofillHints.name],
            enabled: !_busy,
            maxLength: 50,
            textInputAction: TextInputAction.next,
            validator: (value) => (value ?? '').trim().characters.length < 2
                ? 'Enter a name with at least 2 characters.'
                : null,
          ),
          const SizedBox(height: 11),
          AppTextField(
            controller: _bio,
            label: 'Bio (optional)',
            enabled: !_busy,
            maxLines: 3,
            maxLength: 240,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
          ),
          const SizedBox(height: 12),
          AppButton(
            label: setup ? 'Finish setup' : 'Save changes',
            busy: _saving,
            onPressed: _busy ? null : _save,
          ),
          if (setup)
            TextButton(
              onPressed: _busy ? null : _signOut,
              child: Text(_signingOut ? 'Signing out…' : 'Sign out'),
            ),
        ],
      ),
    );
  }
}
