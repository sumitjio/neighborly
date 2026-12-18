import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';

import '../models/profile_document.dart';

const avatarSizeLimit = 1024 * 1024;

class FirebaseProfileSource {
  FirebaseProfileSource(this._db, this._storage);

  final FirebaseFirestore _db;
  final FirebaseStorage _storage;

  DocumentReference<Map<String, dynamic>> _document(String uid) =>
      _db.collection('users').doc(uid);

  Stream<ProfileDocument?> watch(String uid) {
    final updates = _document(uid)
        .snapshots(includeMetadataChanges: true)
        .where((snapshot) {
          // An empty local cache does not establish that onboarding is needed.
          return snapshot.exists || !snapshot.metadata.isFromCache;
        })
        .map((snapshot) {
          final data = snapshot.data();
          return data == null ? null : ProfileDocument.fromJson(data);
        });
    return Stream.multi((controller) {
      final timeout = Timer(const Duration(seconds: 15), () {
        controller.addError(
          TimeoutException('Profile membership lookup timed out.'),
        );
      });
      final listener = updates.listen(
        (profile) {
          timeout.cancel();
          controller.add(profile);
        },
        onError: (Object error, StackTrace stack) {
          timeout.cancel();
          controller.addError(error, stack);
        },
        onDone: () {
          timeout.cancel();
          controller.close();
        },
      );
      controller.onCancel = () {
        timeout.cancel();
        return listener.cancel();
      };
    });
  }

  Stream<bool> watchCacheStatus(String uid) =>
      _document(uid)
          .snapshots(includeMetadataChanges: true)
          .map((snapshot) => snapshot.metadata.isFromCache)
          .distinct();

  DocumentReference<Map<String, dynamic>> _privacy(String uid) =>
      _document(uid).collection('settings').doc('privacy');

  Stream<bool> watchAllowNewChats(String uid) => _privacy(uid)
      .snapshots()
      .map((snapshot) => snapshot.data()?['allowNewChats'] as bool? ?? true);

  Future<void> setAllowNewChats(String uid, bool allowed) => _privacy(
    uid,
  ).set({'allowNewChats': allowed, 'updatedAt': FieldValue.serverTimestamp()});

  Future<Uint8List?> loadAvatar(String path) =>
      _storage.ref(path).getData(avatarSizeLimit);

  Future<String> uploadAvatar(String uid, Uint8List bytes) async {
    final path = 'avatars/$uid/${const Uuid().v4()}.jpg';
    await _storage
        .ref(path)
        .putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    return path;
  }

  Future<void> save({
    required String uid,
    required String displayName,
    required String bio,
    required String? newAvatarPath,
    required bool removeAvatar,
  }) async {
    final reference = _document(uid);
    await _db.runTransaction((transaction) async {
      final previous = await transaction.get(reference);
      final previousAvatar = previous.data()?['avatarPath'] as String?;
      final profile = ProfileDocument(
        displayName: displayName,
        bio: bio,
        avatarPath: removeAvatar ? null : newAvatarPath ?? previousAvatar,
      );
      transaction.set(reference, {
        ...profile.toJson(),
        'createdAt':
            previous.data()?['createdAt'] ?? FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
