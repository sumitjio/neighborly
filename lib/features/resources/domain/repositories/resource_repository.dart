import 'dart:typed_data';

import '../entities/neighbor_listing.dart';

abstract interface class ResourceRepository {
  Stream<List<NeighborListing>> watchListings(ResourceQuery query);
  Stream<NeighborListing?> watchListing(ListingKey key);
  Stream<List<ListingResponse>> watchResponses(NeighborListing listing);
  Stream<ListingResponse?> watchMyResponse(NeighborListing listing, String uid);
  Stream<List<ProviderReview>> watchReviews(String id);
  Future<Uint8List?> readPhoto(String path);

  Future<String> create({
    required ListingKind kind,
    required String community,
    required String uid,
    required String title,
    required String description,
    required String category,
    Uint8List? photo,
  });
  Future<void> respond(
    NeighborListing listing,
    String uid,
    String note,
    DateTime? due,
  );
  Future<void> decide(
    NeighborListing listing,
    String uid, {
    required bool accept,
  });
  Future<void> close(NeighborListing listing);
  Future<void> returnItem(NeighborListing listing);
  Future<void> changeDue(NeighborListing listing, DateTime date);
  Future<void> review(String service, String uid, String text, int rating);
  Future<void> reportItem(NeighborListing listing, String uid, String reason);
}
