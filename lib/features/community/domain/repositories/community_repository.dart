import '../entities/community.dart';

abstract interface class CommunityRepository {
  Stream<List<Community>> discover(String area);
  Stream<Community?> watch(String id);
  Stream<List<CommunityMember>> memberships(String uid);
  Stream<List<CommunityMember>> members(String id);
  Stream<MembershipRequest?> request(String id, String uid);
  Stream<List<MembershipRequest>> pending(String id);

  Future<String> create({
    required String uid,
    required String name,
    required String area,
    required String description,
    required CommunityAccess access,
  });
  Future<void> join(Community community, String uid);
  Future<void> review(
    String id,
    MembershipRequest request,
    String reviewer, {
    required bool approve,
  });
  Future<void> changeRole(String id, String uid, MemberRole role);
}
