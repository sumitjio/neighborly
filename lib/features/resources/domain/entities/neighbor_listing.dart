enum ListingKind {
  help('help_requests', 'Help requests', 'Request help', [
    'Errands',
    'Home',
    'Transport',
    'Other',
  ]),
  item('items', 'Borrow and lend', 'List an item', [
    'Tools',
    'Garden',
    'Kitchen',
    'Other',
  ]),
  service('service_providers', 'Local services', 'List a service', [
    'Plumber',
    'Electrician',
    'Tutor',
    'Mechanic',
    'Cleaner',
  ]),
  lostFound('lost_found', 'Lost and found', 'Add a listing', ['Lost', 'Found']);

  const ListingKind(
    this.collection,
    this.label,
    this.createLabel,
    this.categories,
  );

  final String collection;
  final String label;
  final String createLabel;
  final List<String> categories;
}

enum ListingStatus { open, matched, closed }

enum ResponseStatus { pending, accepted, declined, completed }

class NeighborListing {
  const NeighborListing({
    required this.id,
    required this.kind,
    required this.communityId,
    required this.authorId,
    required this.author,
    required this.title,
    required this.description,
    required this.category,
    required this.status,
    this.photoPath,
    this.activeUid,
    this.due,
  });

  final String id;
  final ListingKind kind;
  final String communityId;
  final String authorId;
  final String author;
  final String title;
  final String description;
  final String category;
  final ListingStatus status;
  final String? photoPath;
  final String? activeUid;
  final DateTime? due;
}

class ListingResponse {
  const ListingResponse({
    required this.uid,
    required this.name,
    required this.note,
    required this.status,
    this.due,
  });

  final String uid;
  final String name;
  final String note;
  final ResponseStatus status;
  final DateTime? due;
}

class ProviderReview {
  const ProviderReview({
    required this.name,
    required this.text,
    required this.rating,
  });

  final String name;
  final String text;
  final int rating;
}

typedef ResourceQuery = ({
  ListingKind kind,
  String communityId,
  String search,
  String? category,
});
typedef ListingKey = ({ListingKind kind, String id});
