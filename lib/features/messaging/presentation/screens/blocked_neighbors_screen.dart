import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_widgets.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../providers/chat_providers.dart';

class BlockedNeighborsScreen extends ConsumerWidget {
  const BlockedNeighborsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(accountProvider).value?.uid;
    return Scaffold(
      appBar: AppBar(title: const Text('Blocked neighbors')),
      body: ref
          .watch(blockedNeighborsProvider)
          .when(
            loading: () =>
                const LoadingView(message: 'Opening blocked neighbors…'),
            error: (_, _) => ErrorState(
              title: 'Couldn’t load your list',
              message: 'Check your connection, then try again.',
              onRetry: () => ref.invalidate(blockedNeighborsProvider),
            ),
            data: (blocked) => blocked.isEmpty || uid == null
                ? const EmptyState(
                    icon: Icons.block_outlined,
                    title: 'No blocked neighbors',
                    message:
                        'You can block a neighbor from a private conversation.',
                  )
                : Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: ListView(
                        padding: const EdgeInsets.all(24),
                        children: [
                          for (final other in blocked)
                            ListTile(
                              title: Text(other.name),
                              trailing: TextButton(
                                onPressed: () async {
                                  try {
                                    await ref
                                        .read(chatRepositoryProvider)
                                        .setBlocked(
                                          uid,
                                          other.uid,
                                          other.name,
                                          false,
                                        );
                                  } catch (_) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Couldn’t unblock this neighbor.',
                                          ),
                                        ),
                                      );
                                    }
                                  }
                                },
                                child: const Text('Unblock'),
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
