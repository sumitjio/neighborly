class UserProfile {
  const UserProfile({
    required this.uid,
    required this.displayName,
    required this.bio,
    this.avatarPath,
  });

  final String uid;
  final String displayName;
  final String bio;
  final String? avatarPath;
}
