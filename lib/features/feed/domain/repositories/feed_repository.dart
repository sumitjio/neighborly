import 'dart:typed_data';

import '../entities/community_post.dart';

abstract interface class FeedRepository {
  Stream<List<CommunityPost>> watchFeed(FeedQuery query);
  Stream<List<CommunityPost>> watchAuthored(String community, String uid);
  Stream<CommunityPost?> watchPost(String id);
  Stream<bool> watchLike(String id, String uid);
  Stream<List<PostComment>> watchComments(String id, String? parentId);
  Future<Uint8List?> readImage(String path);

  Future<String> create({
    required String communityId,
    required String uid,
    required PostCategory category,
    required String text,
    Uint8List? photo,
  });
  Future<void> toggleLike(String id, String uid);
  Future<void> comment(String id, String uid, String text, {String? parentId});
  Future<void> delete(String id);
  Future<void> report(String id, String uid, String reason);
}
