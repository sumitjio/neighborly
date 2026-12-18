import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/user_profile.dart';

part 'profile_document.freezed.dart';
part 'profile_document.g.dart';

@freezed
abstract class ProfileDocument with _$ProfileDocument {
  const ProfileDocument._();

  const factory ProfileDocument({
    required String displayName,
    required String bio,
    String? avatarPath,
  }) = _ProfileDocument;

  factory ProfileDocument.fromJson(Map<String, dynamic> json) =>
      _$ProfileDocumentFromJson(json);

  UserProfile toEntity(String uid) => UserProfile(
    uid: uid,
    displayName: displayName,
    bio: bio,
    avatarPath: avatarPath,
  );
}
