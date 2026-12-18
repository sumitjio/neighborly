import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/community.dart';
import '../../domain/repositories/community_repository.dart';
import '../datasources/firebase_community_source.dart';
import '../models/community_documents.dart';

class FirebaseCommunityRepository implements CommunityRepository {
  FirebaseCommunityRepository(this._source);

  final FirebaseCommunitySource _source;

  @override
  Stream<List<Community>> discover(String area) {
    final normalized = area.trim().toLowerCase();
    final query = normalized.isEmpty
        ? _source.communities
        : _source.communities.where('areaKey', isEqualTo: normalized);
    return query
        .orderBy('createdAt', descending: true)
        .limit(40)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(readCommunity).nonNulls.toList());
  }

  @override
  Stream<Community?> watch(String id) =>
      _source.communities.doc(id).snapshots().map(readCommunity);

  @override
  Stream<List<CommunityMember>> memberships(String uid) => _source.db
      .collectionGroup('members')
      .where('uid', isEqualTo: uid)
      .limit(60)
      .snapshots()
      .map((snapshot) => snapshot.docs.map(readMember).toList());

  @override
  Stream<List<CommunityMember>> members(String id) => _source
      .members(id)
      .orderBy('joinedAt')
      .limit(100)
      .snapshots()
      .map((snapshot) => snapshot.docs.map(readMember).toList());

  @override
  Stream<MembershipRequest?> request(String id, String uid) =>
      _source.request(id, uid).snapshots().map(readRequest);

  @override
  Stream<List<MembershipRequest>> pending(String id) => _source.requests
      .where('communityId', isEqualTo: id)
      .where('status', isEqualTo: RequestStatus.pending.name)
      .orderBy('submittedAt')
      .limit(50)
      .snapshots()
      .map((snapshot) => snapshot.docs.map(readRequest).nonNulls.toList());

  @override
  Future<String> create({
    required String uid,
    required String name,
    required String area,
    required String description,
    required CommunityAccess access,
  }) async {
    final community = _source.communities.doc();
    await _source.db.runTransaction((transaction) async {
      final profile = await transaction.get(_source.profile(uid));
      final displayName = profile.data()?['displayName'] as String?;
      if (displayName == null) throw StateError('Create your profile first.');
      transaction.set(community, {
        'name': name,
        'area': area,
        'areaKey': area.toLowerCase(),
        'description': description,
        'ownerId': uid,
        'access': access.name,
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.set(
        _source.members(community.id).doc(uid),
        _member(community.id, uid, displayName, MemberRole.owner),
      );
    });
    return community.id;
  }

  @override
  Future<void> join(Community community, String uid) async {
    final member = _source.members(community.id).doc(uid);
    final request = _source.request(community.id, uid);
    await _source.db.runTransaction((transaction) async {
      final current = await transaction.get(member);
      if (current.exists) return;
      final profile = await transaction.get(_source.profile(uid));
      final name = profile.data()?['displayName'] as String?;
      if (name == null) throw StateError('Create your profile first.');
      if (community.access == CommunityAccess.open) {
        transaction.set(
          member,
          _member(community.id, uid, name, MemberRole.member),
        );
      } else {
        final existing = await transaction.get(request);
        if (existing.exists) return;
        transaction.set(request, {
          'communityId': community.id,
          'uid': uid,
          'displayName': name,
          'status': RequestStatus.pending.name,
          'submittedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  @override
  Future<void> review(
    String id,
    MembershipRequest request,
    String reviewer, {
    required bool approve,
  }) async {
    final reference = _source.requests.doc(request.id);
    await _source.db.runTransaction((transaction) async {
      final current = readRequest(await transaction.get(reference));
      if (current == null || current.status != RequestStatus.pending) return;
      if (approve) {
        transaction.set(
          _source.members(id).doc(current.uid),
          _member(id, current.uid, current.name, MemberRole.member),
        );
      }
      transaction.update(reference, {
        'status':
            (approve ? RequestStatus.approved : RequestStatus.rejected).name,
        'reviewedBy': reviewer,
        'reviewedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> changeRole(String id, String uid, MemberRole role) =>
      _source.members(id).doc(uid).update({'role': role.name});

  Map<String, Object> _member(
    String id,
    String uid,
    String name,
    MemberRole role,
  ) => {
    'communityId': id,
    'uid': uid,
    'displayName': name,
    'role': role.name,
    'joinedAt': FieldValue.serverTimestamp(),
  };
}
