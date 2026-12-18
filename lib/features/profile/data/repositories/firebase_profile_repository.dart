import 'dart:typed_data';

import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';
import '../datasources/firebase_profile_source.dart';

class FirebaseProfileRepository implements ProfileRepository {
  FirebaseProfileRepository(this._source);

  final FirebaseProfileSource _source;

  @override
  Stream<UserProfile?> watch(String uid) =>
      _source.watch(uid).map((profile) => profile?.toEntity(uid));

  @override
  Future<Uint8List?> loadAvatar(String path) => _source.loadAvatar(path);

  @override
  Stream<bool> watchCacheStatus(String uid) => _source.watchCacheStatus(uid);

  @override
  Stream<bool> watchAllowNewChats(String uid) =>
      _source.watchAllowNewChats(uid);

  @override
  Future<void> setAllowNewChats(String uid, bool allowed) =>
      _source.setAllowNewChats(uid, allowed);

  @override
  Future<void> save({
    required String uid,
    required String displayName,
    required String bio,
    Uint8List? avatar,
    bool removeAvatar = false,
  }) async {
    final avatarPath = avatar == null
        ? null
        : await _source.uploadAvatar(uid, avatar);
    await _source.save(
      uid: uid,
      displayName: displayName,
      bio: bio,
      newAvatarPath: avatarPath,
      removeAvatar: removeAvatar,
    );
  }
}
