import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/app_widgets.dart';
import '../../../resources/domain/entities/neighbor_listing.dart';
import '../../domain/entities/community.dart';
import '../providers/community_providers.dart';
import '../widgets/community_card.dart';

class ExploreCommunitiesScreen extends ConsumerStatefulWidget {
  const ExploreCommunitiesScreen({super.key, this.showJoined = false});

  final bool showJoined;

  @override
  ConsumerState<ExploreCommunitiesScreen> createState() =>
      _ExploreCommunitiesScreenState();
}

class _ExploreCommunitiesScreenState
    extends ConsumerState<ExploreCommunitiesScreen> {
  final _area = TextEditingController();
  String _filter = '';
  late bool _joined = widget.showJoined;

  @override
  void dispose() {
    _area.dispose();
    super.dispose();
  }

  void _search() {
    FocusScope.of(context).unfocus();
    setState(() => _filter = _area.text.trim().toLowerCase());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      children: [
        Text('Explore', style: theme.textTheme.headlineLarge),
        const SizedBox(height: 5),
        Text(
          'Find a neighborhood by city or area.',
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final kind in ListingKind.values)
              ActionChip(
                label: Text(kind.label),
                onPressed: () => context.push('/resources/${kind.name}'),
              ),
          ],
        ),
        const SizedBox(height: 19),
        AppButton(
          label: 'Create a community',
          outlined: true,
          icon: const Icon(Icons.add_rounded),
          onPressed: () => context.push('/explore/create'),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Discover'),
              selected: !_joined,
              onSelected: (_) => setState(() => _joined = false),
            ),
            ChoiceChip(
              label: const Text('My communities'),
              selected: _joined,
              onSelected: (_) => setState(() => _joined = true),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (_joined)
          const _JoinedCommunities()
        else ...[
          AppTextField(
            controller: _area,
            label: 'City or area',
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            suffixIcon: IconButton(
              tooltip: 'Search communities',
              onPressed: _search,
              icon: const Icon(Icons.search_rounded),
            ),
          ),
          if (_filter.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () {
                  _area.clear();
                  _search();
                },
                label: const Text('Clear area filter'),
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
            ),
          const SizedBox(height: 14),
          _DiscoveryResults(area: _filter),
        ],
      ],
    );
  }
}

class _DiscoveryResults extends ConsumerWidget {
  const _DiscoveryResults({required this.area});
  final String area;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = discoverCommunitiesProvider(area);
    return ref
        .watch(provider)
        .when(
          loading: () => const Padding(
            padding: EdgeInsets.all(26),
            child: LoadingView(message: 'Finding communities…'),
          ),
          error: (_, _) => ErrorState(
            title: 'Couldn’t find communities',
            message: 'Check your connection, then search again.',
            onRetry: () => ref.invalidate(provider),
          ),
          data: (results) => results.isEmpty
              ? EmptyState(
                  icon: Icons.map_outlined,
                  title: area.isEmpty
                      ? 'No communities yet'
                      : 'No communities in this area',
                  message: area.isEmpty
                      ? 'Create the first neighborhood community.'
                      : 'Try another city or area, or start a community here.',
                )
              : Column(
                  children: [
                    for (final community in results)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: CommunityCard(
                          community: community,
                          onPressed: () =>
                              context.push('/explore/${community.id}'),
                        ),
                      ),
                  ],
                ),
        );
  }
}

class _JoinedCommunities extends ConsumerWidget {
  const _JoinedCommunities();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeMembershipProvider)?.communityId;
    return ref
        .watch(myMembershipsProvider)
        .when(
          loading: () => const LoadingView(message: 'Loading memberships…'),
          error: (_, _) => ErrorState(
            title: 'Couldn’t load memberships',
            message: 'Check your connection, then try again.',
            onRetry: () => ref.invalidate(myMembershipsProvider),
          ),
          data: (memberships) => memberships.isEmpty
              ? const EmptyState(
                  icon: Icons.groups_outlined,
                  title: 'No memberships yet',
                  message: 'Open Discover to find a community to join.',
                )
              : Column(
                  children: [
                    for (final membership in memberships)
                      _JoinedCommunity(
                        member: membership,
                        active: active == membership.communityId,
                      ),
                  ],
                ),
        );
  }
}

class _JoinedCommunity extends ConsumerWidget {
  const _JoinedCommunity({required this.member, required this.active});
  final CommunityMember member;
  final bool active;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = communityProvider(member.communityId);
    return ref
        .watch(provider)
        .when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => ListTile(
            title: const Text('Couldn’t load this community'),
            trailing: IconButton(
              tooltip: 'Retry',
              onPressed: () => ref.invalidate(provider),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ),
          data: (community) => community == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: CommunityCard(
                    community: community,
                    role: member.role,
                    active: active,
                    onPressed: () => context.push('/explore/${community.id}'),
                  ),
                ),
        );
  }
}
