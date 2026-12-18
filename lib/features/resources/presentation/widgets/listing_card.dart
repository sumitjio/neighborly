import 'package:flutter/material.dart';

import '../../../../core/widgets/app_widgets.dart';
import '../../domain/entities/neighbor_listing.dart';

class HelpRequestCard extends StatelessWidget {
  const HelpRequestCard({super.key, required this.listing, required this.open});
  final NeighborListing listing;
  final VoidCallback open;

  @override
  Widget build(BuildContext context) => ListingCard(
    listing: listing,
    icon: Icons.volunteer_activism_outlined,
    open: open,
  );
}

class ItemListingCard extends StatelessWidget {
  const ItemListingCard({super.key, required this.listing, required this.open});
  final NeighborListing listing;
  final VoidCallback open;

  @override
  Widget build(BuildContext context) => ListingCard(
    listing: listing,
    icon: Icons.inventory_2_outlined,
    open: open,
  );
}

class ListingCard extends StatelessWidget {
  const ListingCard({
    super.key,
    required this.listing,
    required this.icon,
    required this.open,
  });
  final NeighborListing listing;
  final IconData icon;
  final VoidCallback open;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          onTap: open,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 17,
            vertical: 7,
          ),
          leading: CircleAvatar(
            backgroundColor: theme.colorScheme.primaryContainer,
            foregroundColor: theme.colorScheme.onPrimaryContainer,
            child: Icon(icon),
          ),
          title: Text(listing.title, style: theme.textTheme.titleMedium),
          subtitle: Text('${listing.category} · ${listingState(listing)}'),
          trailing: const Icon(Icons.chevron_right_rounded),
        ),
      ),
    );
  }
}

String listingState(NeighborListing listing) =>
    switch ((listing.kind, listing.status)) {
      (ListingKind.item, ListingStatus.open) => 'Available',
      (ListingKind.item, ListingStatus.matched) => 'Borrowed',
      (ListingKind.lostFound, ListingStatus.closed) => 'Recovered',
      (_, ListingStatus.open) => 'Open',
      (_, ListingStatus.matched) => 'In progress',
      (_, ListingStatus.closed) => 'Closed',
    };
