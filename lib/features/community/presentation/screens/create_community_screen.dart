import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/app_widgets.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/community.dart';
import '../providers/community_providers.dart';

class CreateCommunityScreen extends ConsumerStatefulWidget {
  const CreateCommunityScreen({super.key});

  @override
  ConsumerState<CreateCommunityScreen> createState() =>
      _CreateCommunityScreenState();
}

class _CreateCommunityScreenState extends ConsumerState<CreateCommunityScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _area = TextEditingController();
  final _description = TextEditingController();
  CommunityAccess _access = CommunityAccess.approval;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _area.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final uid = ref.read(accountProvider).value?.uid;
    if (_saving || uid == null || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final id = await ref
          .read(communityRepositoryProvider)
          .create(
            uid: uid,
            name: _name.text.trim(),
            area: _area.text.trim(),
            description: _description.text.trim(),
            access: _access,
          );
      if (mounted) context.go('/explore/$id');
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Couldn’t create your community. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('New community')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
          children: [
            Text('Start a neighborhood', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 6),
            Text(
              'Give neighbors a way to recognize and find your community.',
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 20),
            if (_error case final message?) ...[
              InlineNotice(message),
              const SizedBox(height: 16),
            ],
            AppTextField(
              controller: _name,
              label: 'Community name',
              maxLength: 80,
              enabled: !_saving,
              textInputAction: TextInputAction.next,
              validator: (value) => (value ?? '').trim().length < 3
                  ? 'Enter at least 3 characters.'
                  : null,
            ),
            const SizedBox(height: 10),
            AppTextField(
              controller: _area,
              label: 'City or area',
              maxLength: 80,
              enabled: !_saving,
              textInputAction: TextInputAction.next,
              validator: (value) => (value ?? '').trim().length < 2
                  ? 'Enter a city or area.'
                  : null,
            ),
            const SizedBox(height: 10),
            AppTextField(
              controller: _description,
              label: 'Description (optional)',
              maxLength: 400,
              maxLines: 3,
              enabled: !_saving,
              keyboardType: TextInputType.multiline,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<CommunityAccess>(
              initialValue: _access,
              decoration: const InputDecoration(labelText: 'Membership'),
              items: const [
                DropdownMenuItem(
                  value: CommunityAccess.approval,
                  child: Text('Approval required'),
                ),
                DropdownMenuItem(
                  value: CommunityAccess.open,
                  child: Text('Anyone verified can join'),
                ),
              ],
              onChanged: _saving
                  ? null
                  : (access) {
                      if (access != null) setState(() => _access = access);
                    },
            ),
            const SizedBox(height: 8),
            const Text(
              'Your name, area, and description appear in discovery. Only members can see the member list.',
            ),
            const SizedBox(height: 18),
            AppButton(
              label: 'Create community',
              busy: _saving,
              onPressed: _create,
            ),
          ],
        ),
      ),
    );
  }
}
