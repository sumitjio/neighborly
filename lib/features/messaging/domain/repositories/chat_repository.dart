import 'dart:typed_data';

import '../entities/conversation.dart';

abstract interface class ChatRepository {
  Stream<List<Conversation>> list(String uid);
  Stream<Conversation?> watch(String id);
  Stream<List<ChatMessage>> messages(String id, int limit);
  Stream<List<BlockedNeighbor>> blocked(String uid);
  Future<Uint8List?> readImage(String path);
  Future<String> open(String community, String uid, String peer);
  Future<void> send(String id, String uid, String text, Uint8List? photo);
  Future<void> markRead(String id, String uid, String lastVisibleMessage);
  Future<void> setBlocked(String uid, String peer, String name, bool blocked);
  Future<void> report(String id, String uid, String reason);
}
