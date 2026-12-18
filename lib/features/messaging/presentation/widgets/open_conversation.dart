import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../auth/presentation/providers/auth_providers.dart';
import '../providers/chat_providers.dart';

Future<void> openConversation(
  BuildContext context,
  WidgetRef ref,
  String community,
  String peer,
) async {
  final uid = ref.read(accountProvider).value?.uid;
  if (uid == null || uid == peer) return;
  try {
    final id = await ref
        .read(chatRepositoryProvider)
        .open(community, uid, peer);
    if (context.mounted) context.push('/messages/chat/$id');
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Couldn’t open a private conversation with this neighbor.',
          ),
        ),
      );
    }
  }
}
