import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/firebase/firebase_services.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/datasources/firebase_chat_source.dart';
import '../../data/repositories/firebase_chat_repository.dart';
import '../../domain/entities/conversation.dart';
import '../../domain/repositories/chat_repository.dart';

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  final services = ref.watch(firebaseServicesProvider);
  return FirebaseChatRepository(
    FirebaseChatSource(services.firestore, services.storage),
  );
});

final conversationsProvider = StreamProvider.autoDispose<List<Conversation>>((
  ref,
) {
  final uid = ref.watch(accountProvider).value?.uid;
  return uid == null
      ? Stream.value(const [])
      : ref.watch(chatRepositoryProvider).list(uid);
});
final conversationProvider = StreamProvider.autoDispose
    .family<Conversation?, String>(
      (ref, id) => ref.watch(chatRepositoryProvider).watch(id),
    );
final messagesProvider = StreamProvider.autoDispose
    .family<List<ChatMessage>, ({String id, int limit})>(
      (ref, query) =>
          ref.watch(chatRepositoryProvider).messages(query.id, query.limit),
    );
final blockedNeighborsProvider =
    StreamProvider.autoDispose<List<BlockedNeighbor>>((ref) {
      final uid = ref.watch(accountProvider).value?.uid;
      return uid == null
          ? Stream.value(const [])
          : ref.watch(chatRepositoryProvider).blocked(uid);
    });
final chatImageProvider = FutureProvider.autoDispose.family<Uint8List?, String>(
  (ref, path) => ref.watch(chatRepositoryProvider).readImage(path),
  retry: (_, _) => null,
);
