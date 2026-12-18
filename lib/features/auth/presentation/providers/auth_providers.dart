import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/firebase/firebase_services.dart';
import '../../../../core/firebase/push_registration.dart';
import '../../data/datasources/firebase_auth_source.dart';
import '../../data/repositories/firebase_auth_repository.dart';
import '../../domain/entities/account.dart';
import '../../domain/repositories/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final services = ref.watch(firebaseServicesProvider);
  return FirebaseAuthRepository(
    FirebaseAuthSource(
      services.auth,
      beforeSignOut: () => detachPush(services, services.auth.currentUser?.uid),
    ),
  );
});

final accountProvider = StreamProvider<Account?>(
  (ref) => ref.watch(authRepositoryProvider).watchAccount(),
);
