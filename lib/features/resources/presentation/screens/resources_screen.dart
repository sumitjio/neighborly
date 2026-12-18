import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/app_widgets.dart';
import '../../../community/presentation/providers/community_providers.dart';
import '../../domain/entities/neighbor_listing.dart';
import '../providers/resource_providers.dart';
import '../widgets/listing_card.dart';

class ResourcesScreen extends ConsumerStatefulWidget {
  const ResourcesScreen({super.key, required this.kind});
  final ListingKind kind;

  @override
  ConsumerState<ResourcesScreen> createState() => _ResourcesScreenState();
}

class _ResourcesScreenState extends ConsumerState<ResourcesScreen> {
  final _searchField = TextEditingController();
  String _search = '';
  String? _category;

  @override
  void dispose() {
    _searchField.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = ref.watch(activeMembershipProvider);
    final kind = widget.kind;
    final query = active == null
        ? null
        : listingsProvider((
            kind: kind,
            communityId: active.communityId,
            search: _search,
            category: _category,
          ));
    return Scaffold(
      appBar: AppBar(title: Text(kind.label)),
      body: query == null
          ? EmptyState(
              icon: Icons.groups_outlined,
              title: 'Join a neighborhood first',
              message:
                  'Listings are shared with members of your active community.',
              action: AppButton(
                label: 'Explore communities',
                onPressed: () => context.go('/explore'),
              ),
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 670),
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.all(20),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppButton(
                              label: kind.createLabel,
                              icon: const Icon(Icons.add_rounded, size: 20),
                              onPressed: () =>
                                  context.push('/resources/${kind.name}/new'),
                            ),
                            if (kind == ListingKind.lostFound) ...[
                              const SizedBox(height: 12),
                              AppTextField(
                                controller: _searchField,
                                label: 'Search listing titles',
                                textInputAction: TextInputAction.search,
                                onSubmitted: (value) =>
                                    setState(() => _search = value.trim()),
                                suffixIcon: IconButton(
                                  tooltip: _search.isEmpty
                                      ? 'Search listings'
                                      : 'Clear search',
                                  onPressed: () => setState(() {
                                    if (_search.isEmpty) {
                                      _search = _searchField.text.trim();
                                    } else {
                                      _searchField.clear();
                                      _search = '';
                                    }
                                  }),
                                  icon: Icon(
                                    _search.isEmpty
                                        ? Icons.search_rounded
                                        : Icons.close_rounded,
                                  ),
                                ),
                              ),
                            ],
                            if (_search.isEmpty) ...[
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                children: [
                                  ChoiceChip(
                                    label: const Text('All'),
                                    selected: _category == null,
                                    onSelected: (_) =>
                                        setState(() => _category = null),
                                  ),
                                  for (final category in kind.categories)
                                    ChoiceChip(
                                      label: Text(category),
                                      selected: _category == category,
                                      onSelected: (_) =>
                                          setState(() => _category = category),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    ref
                        .watch(query)
                        .when(
                          loading: () => const SliverToBoxAdapter(
                            child: LoadingView(message: 'Opening listings…'),
                          ),
                          error: (_, _) => SliverToBoxAdapter(
                            child: ErrorState(
                              title: 'Couldn’t load listings',
                              message:
                                  'Check your connection and community access.',
                              onRetry: () => ref.invalidate(query),
                            ),
                          ),
                          data: (listings) => listings.isEmpty
                              ? const SliverToBoxAdapter(
                                  child: EmptyState(
                                    icon: Icons.search_rounded,
                                    title: 'No listings found',
                                    message: 'Try another filter or add a listing for your neighborhood.',
                                  ),
                                )
                              : SliverPadding(
                                  padding: const EdgeInsets.fromLTRB(
                                    20,
                                    0,
                                    20,
                                    26,
                                  ),
                                  sliver: SliverList.builder(
                                    itemCount: listings.length,
                                    itemBuilder: (context, index) {
                                      final listing = listings[index];
                                      void open() => context.push(
                                        '/resources/${kind.name}/${listing.id}',
                                      );
                                      return Padding(
                                        key: ValueKey(listing.id),
                                        padding: const EdgeInsets.only(
                                          bottom: 8,
                                        ),
                                        child: switch (kind) {
                                          ListingKind.help => HelpRequestCard(
                                            listing: listing,
                                            open: open,
                                          ),
                                          ListingKind.item => ItemListingCard(
                                            listing: listing,
                                            open: open,
                                          ),
                                          ListingKind.service => ListingCard(
                                            listing: listing,
                                            icon: Icons.handyman_outlined,
                                            open: open,
                                          ),
                                          ListingKind.lostFound => ListingCard(
                                            listing: listing,
                                            icon: Icons
                                                .location_searching_outlined,
                                            open: open,
                                          ),
                                        },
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
