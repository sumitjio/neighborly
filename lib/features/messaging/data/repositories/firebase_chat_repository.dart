import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/conversation.dart';
import '../../domain/repositories/chat_repository.dart';
import '../datasources/firebase_chat_source.dart';

class FirebaseChatRepository implements ChatRepository {
  FirebaseChatRepository(this._source);
  final FirebaseChatSource _source;

  Conversation? _chat(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data();
    if (data == null) return null;
    return Conversation(
      id: snapshot.id,
      participants: List<String>.from(data['participants'] as List),
      names: Map<String, String>.from(data['names'] as Map),
      unread: Map<String, int>.from(data['unread'] as Map),
      readAt: (data['readAt'] as Map).map(
        (uid, stamp) =>
            MapEntry(uid as String, (stamp as Timestamp?)?.toDate()),
      ),
      preview: data['preview'] as String,
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      lastMessageId: data['lastMessageId'] as String?,
    );
  }

  @override
  Stream<List<Conversation>> list(String uid) => _source.chats
      .where('participants', arrayContains: uid)
      .orderBy('updatedAt', descending: true)
      .limit(50)
      .snapshots()
      .map((snapshot) => snapshot.docs.map(_chat).nonNulls.toList());

  @override
  Stream<Conversation?> watch(String id) =>
      _source.chats.doc(id).snapshots().map(_chat);

  @override
  Stream<List<ChatMessage>> messages(String id, int limit) => _source.chats
      .doc(id)
      .collection('messages')
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs.map((message) {
          final data = message.data();
          return ChatMessage(
            id: message.id,
            sender: data['senderId'] as String,
            text: data['text'] as String,
            imagePath: data['imagePath'] as String?,
            createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
          );
        }).toList(),
      );

  @override
  Stream<List<BlockedNeighbor>> blocked(String uid) => _source
      .blocks(uid)
      .orderBy('createdAt', descending: true)
      .limit(100)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map((doc) => BlockedNeighbor(doc.id, doc.data()['name'] as String))
            .toList(),
      );

  @override
  Future<Uint8List?> readImage(String path) => _source.readImage(path);

  @override
  Future<String> open(String community, String uid, String peer) async {
    if (uid == peer) throw ArgumentError('Choose another community member.');
    final participants = [uid, peer]..sort();
    final chat = _source.chats.doc(participants.join('_'));
    await _source.db.runTransaction((transaction) async {
      if ((await transaction.get(chat)).exists) return;
      final first = (await transaction.get(_source.member(community, uid)))
          .data();
      final second = (await transaction.get(_source.member(community, peer)))
          .data();
      if (first == null || second == null) {
        throw StateError('Both neighbors must belong to the community.');
      }
      transaction.set(chat, {
        'communityId': community,
        'participants': participants,
        'names': {uid: first['displayName'], peer: second['displayName']},
        'unread': {uid: 0, peer: 0},
        'readAt': {uid: null, peer: null},
        'preview': '',
        'lastMessageId': null,
        'lastSender': null,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    return chat.id;
  }

  @override
  Future<void> send(
    String id,
    String uid,
    String text,
    Uint8List? photo,
  ) async {
    final chat = _source.chats.doc(id);
    final message = chat.collection('messages').doc();
    final path = photo == null
        ? null
        : await _source.upload(id, message.id, uid, photo);
    await _source.db.runTransaction((transaction) async {
      final conversation = _chat(await transaction.get(chat));
      if (conversation == null) throw StateError('Conversation unavailable.');
      final peer = conversation.peer(uid);
      transaction.set(message, {
        'senderId': uid,
        'text': text,
        'imagePath': path,
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.update(chat, {
        'unread': {
          ...conversation.unread,
          peer: (conversation.unread[peer] ?? 0) + 1,
        },
        'preview': text.isEmpty ? 'Photo' : text,
        'lastMessageId': message.id,
        'lastSender': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> markRead(
    String id,
    String uid,
    String lastVisibleMessage,
  ) async {
    final chat = _source.chats.doc(id);
    await _source.db.runTransaction((transaction) async {
      final conversation = _chat(await transaction.get(chat));
      if ((conversation?.unread[uid] ?? 0) == 0 ||
          conversation?.lastMessageId != lastVisibleMessage) {
        return;
      }
      transaction.update(chat, {
        'unread.$uid': 0,
        'readAt.$uid': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> setBlocked(String uid, String peer, String name, bool blocked) =>
      blocked
      ? _source.blocks(uid).doc(peer).set({
          'name': name,
          'createdAt': FieldValue.serverTimestamp(),
        })
      : _source.blocks(uid).doc(peer).delete();

  @override
  Future<void> report(String id, String uid, String reason) async {
    final ref = _source.db.collection('reports').doc('chat_${id}_$uid');
    await _source.db.runTransaction((transaction) async {
      if ((await transaction.get(ref)).exists) return;
      transaction.set(ref, {
        'targetType': 'chat',
        'targetId': id,
        'reporterId': uid,
        'reason': reason,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
