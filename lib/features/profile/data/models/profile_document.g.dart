// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile_document.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ProfileDocument _$ProfileDocumentFromJson(Map<String, dynamic> json) =>
    _ProfileDocument(
      displayName: json['displayName'] as String,
      bio: json['bio'] as String,
      avatarPath: json['avatarPath'] as String?,
    );

Map<String, dynamic> _$ProfileDocumentToJson(_ProfileDocument instance) =>
    <String, dynamic>{
      'displayName': instance.displayName,
      'bio': instance.bio,
      'avatarPath': instance.avatarPath,
    };
