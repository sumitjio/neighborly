import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/firebase/firebase_services.dart';
import '../../data/datasources/firebase_resource_source.dart';
import '../../data/repositories/firebase_resource_repository.dart';
import '../../domain/entities/neighbor_listing.dart';
import '../../domain/repositories/resource_repository.dart';

final resourceRepositoryProvider = Provider<ResourceRepository>((ref) {
  final services = ref.watch(firebaseServicesProvider);
  return FirebaseResourceRepository(
    FirebaseResourceSource(services.firestore, services.storage),
  );
});
final listingsProvider = StreamProvider.autoDispose
    .family<List<NeighborListing>, ResourceQuery>(
      (ref, query) =>
          ref.watch(resourceRepositoryProvider).watchListings(query),
    );
final listingProvider = StreamProvider.autoDispose
    .family<NeighborListing?, ListingKey>(
      (ref, key) => ref.watch(resourceRepositoryProvider).watchListing(key),
    );
final responsesProvider = StreamProvider.autoDispose
    .family<List<ListingResponse>, NeighborListing>(
      (ref, listing) =>
          ref.watch(resourceRepositoryProvider).watchResponses(listing),
    );
final myResponseProvider = StreamProvider.autoDispose
    .family<ListingResponse?, ({NeighborListing listing, String uid})>(
      (ref, query) => ref
          .watch(resourceRepositoryProvider)
          .watchMyResponse(query.listing, query.uid),
    );
final reviewsProvider = StreamProvider.autoDispose
    .family<List<ProviderReview>, String>(
      (ref, id) => ref.watch(resourceRepositoryProvider).watchReviews(id),
    );
final listingPhotoProvider = FutureProvider.autoDispose
    .family<Uint8List?, String>(
      (ref, path) => ref.watch(resourceRepositoryProvider).readPhoto(path),
      retry: (_, _) => null,
    );
