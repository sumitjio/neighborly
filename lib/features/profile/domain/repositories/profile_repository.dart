import 'dart:typed_data';

import '../entities/user_profile.dart';

abstract interface class ProfileRepository {
  Stream<UserProfile?> watch(String uid);
  Stream<bool> watchCacheStatus(String uid);
  Stream<bool> watchAllowNewChats(String uid);
  Future<void> setAllowNewChats(String uid, bool allowed);
  Future<Uint8List?> loadAvatar(String path);
  Future<void> save({
    required String uid,
    required String displayName,
    required String bio,
    Uint8List? avatar,
    bool removeAvatar = false,
  });
}
