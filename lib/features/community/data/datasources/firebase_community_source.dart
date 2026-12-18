import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseCommunitySource {
  FirebaseCommunitySource(this.db);

  final FirebaseFirestore db;

  CollectionReference<Map<String, dynamic>> get communities =>
      db.collection('communities');
  CollectionReference<Map<String, dynamic>> get requests =>
      db.collection('community_membership_requests');

  DocumentReference<Map<String, dynamic>> profile(String uid) =>
      db.collection('users').doc(uid);
  DocumentReference<Map<String, dynamic>> request(String id, String uid) =>
      requests.doc('${id}_$uid');
  CollectionReference<Map<String, dynamic>> members(String id) =>
      communities.doc(id).collection('members');
}
