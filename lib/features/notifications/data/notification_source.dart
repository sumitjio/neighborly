import 'package:cloud_firestore/cloud_firestore.dart';

class NeighborNotification {
  const NeighborNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.route,
    required this.read,
    this.createdAt,
  });

  final String id;
  final String kind;
  final String title;
  final String body;
  final String route;
  final bool read;
  final DateTime? createdAt;
}

class NotificationSource {
  NotificationSource(this._db);
  final FirebaseFirestore _db;

  Stream<List<NeighborNotification>> watch(String uid) => _db
      .collection('notifications')
      .where('recipientId', isEqualTo: uid)
      .orderBy('createdAt', descending: true)
      .limit(60)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs.map((doc) {
          final data = doc.data();
          return NeighborNotification(
            id: doc.id,
            kind: data['kind'] as String,
            title: data['title'] as String,
            body: data['body'] as String,
            route: data['route'] as String,
            read: data['readAt'] != null,
            createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
          );
        }).toList(),
      );

  Future<void> markRead(String id) async {
    final ref = _db.collection('notifications').doc(id);
    await _db.runTransaction((transaction) async {
      final record = await transaction.get(ref);
      if (!record.exists || record.data()?['readAt'] != null) return;
      transaction.update(ref, {'readAt': FieldValue.serverTimestamp()});
    });
  }
}
