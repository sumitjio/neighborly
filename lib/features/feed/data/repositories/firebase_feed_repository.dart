import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/community_post.dart';
import '../../domain/repositories/feed_repository.dart';
import '../datasources/firebase_feed_source.dart';

class FirebaseFeedRepository implements FeedRepository {
  FirebaseFeedRepository(this._source);
  final FirebaseFeedSource _source;

  CommunityPost? _post(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data();
    if (data == null) return null;
    return CommunityPost(
      id: snapshot.id,
      communityId: data['communityId'] as String,
      authorId: data['authorId'] as String,
      author: data['author'] as String,
      category: PostCategory.values.byName(data['category'] as String),
      text: data['text'] as String,
      likes: data['likes'] as int,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      imagePath: data['imagePath'] as String?,
    );
  }

  @override
  Stream<List<CommunityPost>> watchFeed(FeedQuery parameters) {
    final query = _source.posts.where(
      'communityId',
      isEqualTo: parameters.communityId,
    );
    return (parameters.category == null
            ? query
            : query.where('category', isEqualTo: parameters.category!.name))
        .orderBy('createdAt', descending: true)
        .limit(parameters.limit)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(_post).nonNulls.toList());
  }

  @override
  Stream<List<CommunityPost>> watchAuthored(String community, String uid) =>
      _source.posts
          .where('communityId', isEqualTo: community)
          .where('authorId', isEqualTo: uid)
          .orderBy('createdAt', descending: true)
          .limit(20)
          .snapshots()
          .map((snapshot) => snapshot.docs.map(_post).nonNulls.toList());

  @override
  Stream<CommunityPost?> watchPost(String id) =>
      _source.posts.doc(id).snapshots().map(_post);

  @override
  Stream<bool> watchLike(String id, String uid) => _source.posts
      .doc(id)
      .collection('likes')
      .doc(uid)
      .snapshots()
      .map((snapshot) => snapshot.exists);

  @override
  Stream<List<PostComment>> watchComments(String id, String? parentId) =>
      _source.posts
          .doc(id)
          .collection('comments')
          .where(
            'parentId',
            isEqualTo: parentId,
            isNull: parentId == null ? true : null,
          )
          .orderBy('createdAt')
          .limit(40)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs.map((doc) {
              final data = doc.data();
              return PostComment(
                id: doc.id,
                author: data['author'] as String,
                message: data['text'] as String,
                createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
              );
            }).toList(),
          );

  @override
  Future<Uint8List?> readImage(String path) => _source.readImage(path);

  @override
  Future<String> create({
    required String communityId,
    required String uid,
    required PostCategory category,
    required String text,
    Uint8List? photo,
  }) async {
    final post = _source.posts.doc();
    final imagePath = photo == null
        ? null
        : await _source.upload(communityId, post.id, uid, photo);
    final author =
        (await _source.profile(uid).get()).data()?['displayName'] as String?;
    if (author == null) throw StateError('Create your profile before posting.');
    await post.set({
      'communityId': communityId,
      'authorId': uid,
      'author': author,
      'category': category.name,
      'text': text,
      'likes': 0,
      'imagePath': imagePath,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return post.id;
  }

  @override
  Future<void> toggleLike(String id, String uid) async {
    final post = _source.posts.doc(id);
    final like = post.collection('likes').doc(uid);
    await _source.db.runTransaction((transaction) async {
      final existing = await transaction.get(like);
      if (existing.exists) {
        transaction.delete(like);
      } else {
        transaction.set(like, {'createdAt': FieldValue.serverTimestamp()});
      }
      transaction.update(post, {
        'likes': FieldValue.increment(existing.exists ? -1 : 1),
      });
    });
  }

  @override
  Future<void> comment(
    String id,
    String uid,
    String text, {
    String? parentId,
  }) async {
    final author =
        (await _source.profile(uid).get()).data()?['displayName'] as String?;
    if (author == null) {
      throw StateError('Create your profile before commenting.');
    }
    await _source.posts.doc(id).collection('comments').add({
      'authorId': uid,
      'author': author,
      'text': text,
      'parentId': parentId,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> delete(String id) => _source.posts.doc(id).delete();

  @override
  Future<void> report(String id, String uid, String reason) async {
    final reference = _source.reports.doc('post_${id}_$uid');
    await _source.db.runTransaction((transaction) async {
      if ((await transaction.get(reference)).exists) return;
      transaction.set(reference, {
        'targetType': 'post',
        'targetId': id,
        'reporterId': uid,
        'reason': reason,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
