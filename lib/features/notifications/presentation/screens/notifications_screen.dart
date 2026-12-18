import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/firebase/firebase_services.dart';
import '../../../../core/firebase/push_registration.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/notification_source.dart';
import '../providers/notification_providers.dart';
import '../widgets/notification_tile.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _enabling = false;
  String? _pushMessage;
  bool _pushError = false;

  Future<void> _enable(String uid) async {
    if (_enabling) return;
    setState(() => _enabling = true);
    try {
      final enabled = await enablePush(ref.read(firebaseServicesProvider), uid);
      if (mounted) {
        setState(() {
          _pushError = !enabled;
          _pushMessage = enabled
              ? 'Push notifications enabled.'
              : 'Allow notifications in device settings to enable push.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _pushError = true;
          _pushMessage =
              'Couldn’t register this device. Wait a moment and try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _enabling = false);
    }
  }

  Future<void> _open(NeighborNotification notification) async {
    if (!notification.read) {
      try {
        await ref.read(notificationSourceProvider).markRead(notification.id);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Couldn’t mark the notification as read.'),
            ),
          );
        }
      }
    }
    if (mounted &&
        RegExp(r'^/(explore|posts|messages/chat|resources/help)/[A-Za-z0-9_]+$')
            .hasMatch(notification.route)) {
      context.push(notification.route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(accountProvider).value?.uid;
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 690),
          child: CustomScrollView(
            slivers: [
              if (nativePushSupported && uid != null)
                SliverPadding(
                  padding: const EdgeInsets.all(20),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      children: [
                        AppButton(
                          label: 'Enable push notifications',
                          busy: _enabling,
                          onPressed: () => _enable(uid),
                        ),
                        if (_pushMessage case final message?)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: InlineNotice(message, error: _pushError),
                          ),
                      ],
                    ),
                  ),
                ),
              ref
                  .watch(notificationsProvider)
                  .when(
                    loading: () => const SliverFillRemaining(
                      child: LoadingView(message: 'Loading notifications…'),
                    ),
                    error: (_, _) => SliverFillRemaining(
                      child: ErrorState(
                        title: 'Couldn’t load notifications',
                        message: 'Check your connection, then try again.',
                        onRetry: () => ref.invalidate(notificationsProvider),
                      ),
                    ),
                    data: (items) => items.isEmpty
                        ? const SliverFillRemaining(
                            hasScrollBody: false,
                            child: EmptyState(
                              icon: Icons.notifications_none_rounded,
                              title: 'You’re all caught up',
                              message: 'New activity from your neighborhood will appear here.',
                            ),
                          )
                        : SliverPadding(
                            padding: const EdgeInsets.all(20),
                            sliver: SliverList.builder(
                              itemCount: items.length,
                              itemBuilder: (_, index) {
                                final item = items[index];
                                return Padding(
                                  key: ValueKey(item.id),
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: NotificationTile(
                                    notification: item,
                                    onOpen: () => _open(item),
                                  ),
                                );
                              },
                            ),
                          ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
