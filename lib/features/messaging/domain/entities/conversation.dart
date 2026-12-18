class Conversation {
  const Conversation({
    required this.id,
    required this.participants,
    required this.names,
    required this.unread,
    required this.readAt,
    required this.preview,
    required this.updatedAt,
    required this.lastMessageId,
  });

  final String id;
  final List<String> participants;
  final Map<String, String> names;
  final Map<String, int> unread;
  final Map<String, DateTime?> readAt;
  final String preview;
  final DateTime? updatedAt;
  final String? lastMessageId;

  String peer(String uid) =>
      participants.firstWhere((participant) => participant != uid);
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.sender,
    required this.text,
    this.imagePath,
    this.createdAt,
  });

  final String id;
  final String sender;
  final String text;
  final String? imagePath;
  final DateTime? createdAt;
}

class BlockedNeighbor {
  const BlockedNeighbor(this.uid, this.name);
  final String uid;
  final String name;
}
