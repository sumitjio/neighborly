import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';

class FirebaseFeedSource {
  FirebaseFeedSource(this.db, this.storage);

  static const maxPhotoBytes = 2 * 1024 * 1024;

  final FirebaseFirestore db;
  final FirebaseStorage storage;

  CollectionReference<Map<String, dynamic>> get posts => db.collection('posts');
  CollectionReference<Map<String, dynamic>> get reports =>
      db.collection('reports');
  DocumentReference<Map<String, dynamic>> profile(String uid) =>
      db.collection('users').doc(uid);

  Future<Uint8List?> readImage(String path) =>
      storage.ref(path).getData(maxPhotoBytes);

  Future<String> upload(
    String community,
    String post,
    String uid,
    Uint8List photo,
  ) async {
    final path = 'post-images/$community/$post/${uid}_${const Uuid().v4()}.jpg';
    await storage
        .ref(path)
        .putData(photo, SettableMetadata(contentType: 'image/jpeg'));
    return path;
  }
}
