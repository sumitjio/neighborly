import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';

class FirebaseChatSource {
  FirebaseChatSource(this.db, this.storage);
  final FirebaseFirestore db;
  final FirebaseStorage storage;

  CollectionReference<Map<String, dynamic>> get chats => db.collection('chats');
  CollectionReference<Map<String, dynamic>> blocks(String uid) =>
      db.collection('users').doc(uid).collection('blocked');
  DocumentReference<Map<String, dynamic>> member(
    String community,
    String uid,
  ) => db
      .collection('communities')
      .doc(community)
      .collection('members')
      .doc(uid);

  Future<Uint8List?> readImage(String path) =>
      storage.ref(path).getData(2 * 1024 * 1024);

  Future<String> upload(
    String chat,
    String message,
    String uid,
    Uint8List photo,
  ) async {
    final path = 'chat-images/$chat/$message/${uid}_${const Uuid().v4()}.jpg';
    await storage
        .ref(path)
        .putData(photo, SettableMetadata(contentType: 'image/jpeg'));
    return path;
  }
}
