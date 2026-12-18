import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/widgets/app_widgets.dart';
import '../features/auth/presentation/providers/auth_providers.dart';
import '../features/community/presentation/providers/community_providers.dart';
import '../features/feed/presentation/widgets/community_feed.dart';
import '../features/notifications/presentation/providers/notification_providers.dart';
import '../features/profile/presentation/providers/profile_providers.dart';

class NeighborhoodShell extends ConsumerWidget {
  const NeighborhoodShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  static const _destinations = [
    NavigationDestination(
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home_rounded),
      label: 'Home',
    ),
    NavigationDestination(
      icon: Icon(Icons.explore_outlined),
      selectedIcon: Icon(Icons.explore_rounded),
      label: 'Explore',
    ),
    NavigationDestination(icon: _CreateIcon(), label: 'Create'),
    NavigationDestination(
      icon: Icon(Icons.chat_bubble_outline_rounded),
      selectedIcon: Icon(Icons.chat_bubble_rounded),
      label: 'Messages',
    ),
    NavigationDestination(
      icon: Icon(Icons.person_outline_rounded),
      selectedIcon: Icon(Icons.person_rounded),
      label: 'Profile',
    ),
  ];

  Future<void> _showCreate(BuildContext context) async {
    final path = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (context) => const _CreateSheet(),
    );
    if (context.mounted && path != null) context.push(path);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final uid = ref.watch(accountProvider).value?.uid;
    final unreadNotifications = ref.watch(unreadNotificationsProvider);
    final cached =
        uid != null && ref.watch(profileCacheStatusProvider(uid)).value == true;
    final index = shell.currentIndex >= 2
        ? shell.currentIndex + 1
        : shell.currentIndex;
    final wide = MediaQuery.sizeOf(context).width >= 930;
    void select(int destination) {
      if (destination == 2) {
        _showCreate(context);
        return;
      }
      final branch = destination > 2 ? destination - 1 : destination;
      shell.goBranch(branch, initialLocation: branch == shell.currentIndex);
    }

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 66,
        leading: const Padding(
          padding: EdgeInsets.only(left: 21, top: 9, bottom: 9, right: 7),
          child: BrandMark(size: 38),
        ),
        title: const Text('Neighborly'),
        actions: [
          IconButton(
            tooltip: unreadNotifications
                ? 'Notifications, unread activity'
                : 'Notifications',
            onPressed: () => context.push('/notifications'),
            icon: Badge(
              isLabelVisible: unreadNotifications,
              child: const Icon(Icons.notifications_none_rounded),
            ),
          ),
        ],
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: index,
              onDestinationSelected: select,
              backgroundColor: theme.colorScheme.surface,
              height: 76,
              destinations: _destinations,
            ),
      body: Row(
        children: [
          if (wide) ...[
            NavigationRail(
              backgroundColor: theme.colorScheme.surface,
              selectedIndex: index,
              onDestinationSelected: select,
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final destination in _destinations)
                  NavigationRailDestination(
                    icon: destination.icon,
                    selectedIcon: destination.selectedIcon,
                    label: Text(destination.label),
                  ),
              ],
            ),
            VerticalDivider(width: 1, color: theme.colorScheme.outlineVariant),
          ],
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  children: [
                    if (cached)
                      const Padding(
                        padding: EdgeInsets.fromLTRB(20, 7, 20, 0),
                        child: InlineNotice(
                          'Showing cached data while Neighborly reconnects.',
                          error: false,
                        ),
                      ),
                    Expanded(child: shell),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CreateIcon extends StatelessWidget {
  const _CreateIcon();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      height: 40,
      width: 40,
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(Icons.add_rounded, color: colors.onPrimary),
    );
  }
}

class _CreateSheet extends StatelessWidget {
  const _CreateSheet();

  static const _actions = [
    (Icons.edit_note_rounded, 'Create post', '/compose'),
    (
      Icons.campaign_outlined,
      'Local announcement',
      '/compose?category=announcement',
    ),
    (Icons.volunteer_activism_outlined, 'Request help', '/resources/help/new'),
    (Icons.handshake_outlined, 'Offer help', '/resources/help'),
    (Icons.inventory_2_outlined, 'Borrow or lend', '/resources/item'),
    (Icons.search_rounded, 'Lost or found', '/resources/lostFound'),
  ];

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Create', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          for (final (icon, title, path) in _actions)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(icon),
              title: Text(title),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.pop(context, path),
            ),
          const SizedBox(height: 8),
          AppButton(
            label: 'Done',
            outlined: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    ),
  );
}

class NeighborhoodHome extends ConsumerWidget {
  const NeighborhoodHome({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(accountProvider).value;
    final profile = account == null
        ? null
        : ref.watch(profileProvider(account.uid)).value;
    final firstName = profile?.displayName.split(RegExp(r'\s+')).first;
    final membership = ref.watch(activeMembershipProvider);
    final community = membership == null
        ? null
        : ref.watch(communityProvider(membership.communityId)).value;
    final theme = Theme.of(context);
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 22),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  firstName == null ? 'Home' : 'Hi, $firstName.',
                  style: theme.textTheme.headlineLarge,
                ),
                const SizedBox(height: 15),
                ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Image.asset(
                          'assets/neighbors.webp',
                          fit: BoxFit.cover,
                          alignment: const Alignment(0, -.42),
                          excludeFromSemantics: true,
                        ),
                      ),
                      const Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0x030b0823), Color(0xe612102c)],
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(23, 125, 23, 22),
                        child: Text(
                          'A little closer to home.',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                if (community != null) ...[
                  AppButton(
                    label: community.name,
                    icon: const Icon(Icons.holiday_village_outlined, size: 19),
                    outlined: true,
                    onPressed: () => context.go('/explore/${community.id}'),
                  ),
                  const SizedBox(height: 16),
                  const _ResourceShortcuts(),
                ] else if (membership == null)
                  AppCard(
                    child: EmptyState(
                      icon: Icons.groups_2_outlined,
                      title: 'Find your neighborhood',
                      message:
                          'Discover and join a local community to get started.',
                      action: AppButton(
                        label: 'Explore neighborhoods',
                        onPressed: () => context.go('/explore'),
                        icon: const Icon(Icons.explore_outlined, size: 18),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (membership != null)
          CommunityFeed(
            key: ValueKey(membership.communityId),
            communityId: membership.communityId,
          ),
      ],
    );
  }
}

class _ResourceShortcuts extends StatelessWidget {
  const _ResourceShortcuts();

  static const _links = [
    (Icons.volunteer_activism_outlined, 'Help requests', '/resources/help'),
    (Icons.inventory_2_outlined, 'Borrow and lend', '/resources/item'),
    (Icons.handyman_outlined, 'Local services', '/resources/service'),
    (Icons.manage_search_outlined, 'Lost and found', '/resources/lostFound'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth < 320
            ? constraints.maxWidth
            : (constraints.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final (icon, label, route) in _links)
              SizedBox(
                width: width,
                child: Material(
                  color: colors.primaryContainer.withValues(alpha: .35),
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => context.push(route),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Icon(icon, color: colors.primary),
                          const SizedBox(width: 10),
                          Expanded(child: Text(label)),
                          const Icon(Icons.chevron_right_rounded, size: 18),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
