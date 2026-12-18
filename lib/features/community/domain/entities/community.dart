enum CommunityAccess { open, approval }

enum MemberRole { owner, admin, member }

enum RequestStatus { pending, approved, rejected }

class Community {
  const Community({
    required this.id,
    required this.name,
    required this.area,
    required this.description,
    required this.access,
  });

  final String id;
  final String name;
  final String area;
  final String description;
  final CommunityAccess access;
}

class CommunityMember {
  const CommunityMember({
    required this.communityId,
    required this.uid,
    required this.name,
    required this.role,
  });

  final String communityId;
  final String uid;
  final String name;
  final MemberRole role;

  bool get canReview => role == MemberRole.owner || role == MemberRole.admin;
}

class MembershipRequest {
  const MembershipRequest({
    required this.id,
    required this.uid,
    required this.name,
    required this.status,
  });

  final String id;
  final String uid;
  final String name;
  final RequestStatus status;
}
