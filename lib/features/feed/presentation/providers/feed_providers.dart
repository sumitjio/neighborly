import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/firebase/firebase_services.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/datasources/firebase_feed_source.dart';
import '../../data/repositories/firebase_feed_repository.dart';
import '../../domain/entities/community_post.dart';
import '../../domain/repositories/feed_repository.dart';

final feedRepositoryProvider = Provider<FeedRepository>((ref) {
  final services = ref.watch(firebaseServicesProvider);
  return FirebaseFeedRepository(
    FirebaseFeedSource(services.firestore, services.storage),
  );
});

final communityFeedProvider = StreamProvider.autoDispose
    .family<List<CommunityPost>, FeedQuery>(
      (ref, query) => ref.watch(feedRepositoryProvider).watchFeed(query),
    );
final postProvider = StreamProvider.autoDispose.family<CommunityPost?, String>(
  (ref, id) => ref.watch(feedRepositoryProvider).watchPost(id),
);

final authoredPostsProvider = StreamProvider.autoDispose
    .family<List<CommunityPost>, ({String community, String uid})>(
      (ref, query) => ref
          .watch(feedRepositoryProvider)
          .watchAuthored(query.community, query.uid),
    );
final myLikeProvider = StreamProvider.autoDispose.family<bool, String>((
  ref,
  id,
) {
  final uid = ref.watch(accountProvider).value?.uid;
  return uid == null
      ? Stream.value(false)
      : ref.watch(feedRepositoryProvider).watchLike(id, uid);
});
final postCommentsProvider = StreamProvider.autoDispose
    .family<List<PostComment>, ({String post, String? parent})>(
      (ref, query) => ref
          .watch(feedRepositoryProvider)
          .watchComments(query.post, query.parent),
    );
final postPhotoProvider = FutureProvider.autoDispose.family<Uint8List?, String>(
  (ref, path) => ref.watch(feedRepositoryProvider).readImage(path),
  retry: (_, _) => null,
);
