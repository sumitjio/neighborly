import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/neighbor_listing.dart';

class FirebaseResourceSource {
  FirebaseResourceSource(this.db, this.storage);

  final FirebaseFirestore db;
  final FirebaseStorage storage;

  CollectionReference<Map<String, dynamic>> listings(ListingKind kind) =>
      db.collection(kind.collection);

  DocumentReference<Map<String, dynamic>> listing(ListingKey key) =>
      listings(key.kind).doc(key.id);

  DocumentReference<Map<String, dynamic>> response(
    NeighborListing listing,
    String uid,
  ) => listing.kind == ListingKind.help
      ? listings(listing.kind).doc(listing.id).collection('offers').doc(uid)
      : db.collection('item_borrow_requests').doc('${listing.id}_$uid');

  Query<Map<String, dynamic>> responses(NeighborListing listing) =>
      listing.kind == ListingKind.help
      ? listings(listing.kind).doc(listing.id).collection('offers')
      : db
            .collection('item_borrow_requests')
            .where('listingId', isEqualTo: listing.id);

  Future<String> name(String uid) async {
    final snapshot = await db.collection('users').doc(uid).get();
    return snapshot.data()?['displayName'] as String? ??
        (throw StateError('Create your profile first.'));
  }

  Future<Uint8List?> readPhoto(String path) =>
      storage.ref(path).getData(2 * 1024 * 1024);

  Future<String> upload(
    ListingKind kind,
    String community,
    String id,
    String uid,
    Uint8List photo,
  ) async {
    final path =
        'community-media/$community/${kind.collection}/$id/${uid}_${const Uuid().v4()}.jpg';
    await storage
        .ref(path)
        .putData(photo, SettableMetadata(contentType: 'image/jpeg'));
    return path;
  }
}
