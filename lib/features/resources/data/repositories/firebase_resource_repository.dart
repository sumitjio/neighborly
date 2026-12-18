import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/neighbor_listing.dart';
import '../../domain/repositories/resource_repository.dart';
import '../datasources/firebase_resource_source.dart';

class FirebaseResourceRepository implements ResourceRepository {
  FirebaseResourceRepository(this._source);

  final FirebaseResourceSource _source;

  NeighborListing? _listing(
    ListingKind kind,
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data();
    if (data == null) return null;
    return NeighborListing(
      id: snapshot.id,
      kind: kind,
      communityId: data['communityId'] as String,
      authorId: data['authorId'] as String,
      author: data['author'] as String,
      title: data['title'] as String,
      description: data['description'] as String,
      category: data['category'] as String,
      status: ListingStatus.values.byName(data['status'] as String),
      photoPath: data['photoPath'] as String?,
      activeUid: data['activeUid'] as String?,
      due: (data['due'] as Timestamp?)?.toDate(),
    );
  }

  ListingResponse? _response(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data();
    if (data == null) return null;
    return ListingResponse(
      uid: data['uid'] as String,
      name: data['name'] as String,
      note: data['note'] as String,
      status: ResponseStatus.values.byName(data['status'] as String),
      due: (data['due'] as Timestamp?)?.toDate(),
    );
  }

  @override
  Stream<List<NeighborListing>> watchListings(ResourceQuery parameters) {
    Query<Map<String, dynamic>> query = _source
        .listings(parameters.kind)
        .where('communityId', isEqualTo: parameters.communityId);
    if (parameters.search.isNotEmpty) {
      final prefix = parameters.search.trim().toLowerCase();
      query = query.orderBy('searchTitle').startAt([prefix]).endAt([
        '$prefix\uf8ff',
      ]);
    } else {
      if (parameters.category case final category?) {
        query = query.where('category', isEqualTo: category);
      }
      query = query.orderBy('createdAt', descending: true);
    }
    return query
        .limit(50)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => _listing(parameters.kind, doc))
              .nonNulls
              .toList(),
        );
  }

  @override
  Stream<NeighborListing?> watchListing(ListingKey key) => _source
      .listing(key)
      .snapshots()
      .map((snapshot) => _listing(key.kind, snapshot));

  @override
  Stream<List<ListingResponse>> watchResponses(NeighborListing listing) =>
      _source
          .responses(listing)
          .orderBy('createdAt')
          .limit(40)
          .snapshots()
          .map((snapshot) => snapshot.docs.map(_response).nonNulls.toList());

  @override
  Stream<ListingResponse?> watchMyResponse(
    NeighborListing listing,
    String uid,
  ) => _source.response(listing, uid).snapshots().map(_response);

  @override
  Stream<List<ProviderReview>> watchReviews(String id) => _source
      .listings(ListingKind.service)
      .doc(id)
      .collection('reviews')
      .orderBy('updatedAt', descending: true)
      .limit(50)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map(
              (doc) => ProviderReview(
                name: doc.data()['name'] as String,
                text: doc.data()['text'] as String,
                rating: doc.data()['rating'] as int,
              ),
            )
            .toList(),
      );

  @override
  Future<Uint8List?> readPhoto(String path) => _source.readPhoto(path);

  @override
  Future<String> create({
    required ListingKind kind,
    required String community,
    required String uid,
    required String title,
    required String description,
    required String category,
    Uint8List? photo,
  }) async {
    final name = await _source.name(uid);
    final entry = _source.listings(kind).doc();
    final photoPath = photo == null
        ? null
        : await _source.upload(kind, community, entry.id, uid, photo);
    await entry.set({
      'communityId': community,
      'authorId': uid,
      'author': name,
      'title': title,
      'searchTitle': title.toLowerCase(),
      'description': description,
      'category': category,
      'status': ListingStatus.open.name,
      'activeUid': null,
      'due': null,
      'photoPath': photoPath,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return entry.id;
  }

  @override
  Future<void> respond(
    NeighborListing listing,
    String uid,
    String note,
    DateTime? due,
  ) async {
    final name = await _source.name(uid);
    final reference = _source.response(listing, uid);
    await _source.db.runTransaction((transaction) async {
      final previous = _response(await transaction.get(reference));
      if (previous?.status == ResponseStatus.pending ||
          previous?.status == ResponseStatus.accepted) {
        return;
      }
      transaction.set(reference, {
        'listingId': listing.id,
        'ownerId': listing.authorId,
        'uid': uid,
        'name': name,
        'note': note,
        'status': ResponseStatus.pending.name,
        'due': due == null ? null : Timestamp.fromDate(due),
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> decide(
    NeighborListing listing,
    String uid, {
    required bool accept,
  }) async {
    final reference = _source.response(listing, uid);
    final entry = _source.listing((kind: listing.kind, id: listing.id));
    await _source.db.runTransaction((transaction) async {
      final response = _response(await transaction.get(reference));
      if (response?.status != ResponseStatus.pending) return;
      transaction.update(reference, {
        'status':
            (accept ? ResponseStatus.accepted : ResponseStatus.declined).name,
      });
      if (accept) {
        transaction.update(entry, {
          'status': ListingStatus.matched.name,
          'activeUid': uid,
          'due': response!.due == null
              ? null
              : Timestamp.fromDate(response.due!),
        });
      }
    });
  }

  @override
  Future<void> close(NeighborListing listing) async {
    final entry = _source.listing((kind: listing.kind, id: listing.id));
    final active = listing.activeUid;
    final batch = _source.db.batch();
    batch.update(entry, {
      'status': ListingStatus.closed.name,
      'activeUid': null,
      'due': null,
    });
    if (active != null) {
      batch.update(_source.response(listing, active), {
        'status': ResponseStatus.completed.name,
      });
    }
    await batch.commit();
  }

  @override
  Future<void> returnItem(NeighborListing listing) async {
    final entry = _source.listing((kind: listing.kind, id: listing.id));
    final batch = _source.db.batch();
    batch.update(entry, {
      'status': ListingStatus.open.name,
      'activeUid': null,
      'due': null,
    });
    batch.update(_source.response(listing, listing.activeUid!), {
      'status': ResponseStatus.completed.name,
    });
    await batch.commit();
  }

  @override
  Future<void> changeDue(NeighborListing listing, DateTime date) async {
    final entry = _source.listing((kind: listing.kind, id: listing.id));
    final batch = _source.db.batch();
    final due = Timestamp.fromDate(date);
    batch.update(entry, {'due': due});
    batch.update(_source.response(listing, listing.activeUid!), {'due': due});
    await batch.commit();
  }

  @override
  Future<void> review(
    String service,
    String uid,
    String text,
    int rating,
  ) async {
    final name = await _source.name(uid);
    await _source
        .listings(ListingKind.service)
        .doc(service)
        .collection('reviews')
        .doc(uid)
        .set({
          'name': name,
          'text': text,
          'rating': rating,
          'updatedAt': FieldValue.serverTimestamp(),
        });
  }

  @override
  Future<void> reportItem(
    NeighborListing listing,
    String uid,
    String reason,
  ) async {
    final document = _source.db
        .collection('reports')
        .doc('item_${listing.id}_$uid');
    await _source.db.runTransaction((transaction) async {
      if ((await transaction.get(document)).exists) return;
      transaction.set(document, {
        'targetType': 'item',
        'targetId': listing.id,
        'reporterId': uid,
        'reason': reason,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
