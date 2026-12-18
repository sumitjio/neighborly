import 'package:flutter/material.dart';

import '../../../../core/widgets/app_widgets.dart';
import '../../data/notification_source.dart';

class NotificationTile extends StatelessWidget {
  const NotificationTile({
    super.key,
    required this.notification,
    required this.onOpen,
  });
  final NeighborNotification notification;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final time = notification.createdAt;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          onTap: onOpen,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 7,
          ),
          leading: CircleAvatar(
            backgroundColor: colors.primaryContainer,
            foregroundColor: colors.onPrimaryContainer,
            child: Icon(switch (notification.kind) {
              'message' => Icons.chat_bubble_outline,
              'membership' => Icons.groups_outlined,
              'announcement' => Icons.campaign_outlined,
              'like' => Icons.favorite_border_rounded,
              'help' => Icons.volunteer_activism_outlined,
              _ => Icons.notifications_outlined,
            }),
          ),
          title: Text(notification.title),
          subtitle: Text(
            time == null
                ? notification.body
                : '${notification.body}\n${MaterialLocalizations.of(context).formatMediumDate(time)}',
          ),
          trailing: notification.read ? null : const Badge(),
        ),
      ),
    );
  }
}
