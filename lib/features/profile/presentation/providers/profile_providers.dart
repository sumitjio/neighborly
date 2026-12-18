import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/firebase/firebase_services.dart';
import '../../data/datasources/firebase_profile_source.dart';
import '../../data/repositories/firebase_profile_repository.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final firebase = ref.watch(firebaseServicesProvider);
  return FirebaseProfileRepository(
    FirebaseProfileSource(firebase.firestore, firebase.storage),
  );
});

final profileProvider = StreamProvider.autoDispose.family<UserProfile?, String>(
  (ref, uid) => ref.watch(profileRepositoryProvider).watch(uid),
);

final profileCacheStatusProvider = StreamProvider.autoDispose
    .family<bool, String>(
      (ref, uid) => ref.watch(profileRepositoryProvider).watchCacheStatus(uid),
    );

final allowNewChatsProvider = StreamProvider.autoDispose.family<bool, String>(
  (ref, uid) => ref.watch(profileRepositoryProvider).watchAllowNewChats(uid),
);

final avatarProvider = FutureProvider.autoDispose.family<Uint8List?, String>(
  (ref, path) => ref.watch(profileRepositoryProvider).loadAvatar(path),
  retry: (_, _) => null,
);
