import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/community.dart';

typedef CommunitySnapshot = DocumentSnapshot<Map<String, dynamic>>;

Community? readCommunity(CommunitySnapshot snapshot) {
  final data = snapshot.data();
  return data == null
      ? null
      : Community(
          id: snapshot.id,
          name: data['name'] as String,
          area: data['area'] as String,
          description: data['description'] as String,
          access: CommunityAccess.values.byName(data['access'] as String),
        );
}

CommunityMember readMember(CommunitySnapshot snapshot) {
  final data = snapshot.data()!;
  return CommunityMember(
    communityId: snapshot.reference.parent.parent!.id,
    uid: data['uid'] as String,
    name: data['displayName'] as String,
    role: MemberRole.values.byName(data['role'] as String),
  );
}

MembershipRequest? readRequest(CommunitySnapshot snapshot) {
  final data = snapshot.data();
  return data == null
      ? null
      : MembershipRequest(
          id: snapshot.id,
          uid: data['uid'] as String,
          name: data['displayName'] as String,
          status: RequestStatus.values.byName(data['status'] as String),
        );
}
