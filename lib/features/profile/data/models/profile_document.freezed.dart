// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'profile_document.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ProfileDocument {

 String get displayName; String get bio; String? get avatarPath;
/// Create a copy of ProfileDocument
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProfileDocumentCopyWith<ProfileDocument> get copyWith => _$ProfileDocumentCopyWithImpl<ProfileDocument>(this as ProfileDocument, _$identity);

  /// Serializes this ProfileDocument to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ProfileDocument;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProfileDocument&&(identical(other.displayName, _this.displayName) || other.displayName == _this.displayName)&&(identical(other.bio, _this.bio) || other.bio == _this.bio)&&(identical(other.avatarPath, _this.avatarPath) || other.avatarPath == _this.avatarPath));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ProfileDocument;
  return Object.hash(runtimeType,_this.displayName,_this.bio,_this.avatarPath);
}

@override
String toString() {
  final _this = this as ProfileDocument;
  return 'ProfileDocument(displayName: ${_this.displayName}, bio: ${_this.bio}, avatarPath: ${_this.avatarPath})';
}


}

/// @nodoc
abstract mixin class $ProfileDocumentCopyWith<$Res>  {
  factory $ProfileDocumentCopyWith(ProfileDocument value, $Res Function(ProfileDocument) _then) = _$ProfileDocumentCopyWithImpl;
@useResult
$Res call({
 String displayName, String bio, String? avatarPath
});




}
/// @nodoc
class _$ProfileDocumentCopyWithImpl<$Res>
    implements $ProfileDocumentCopyWith<$Res> {
  _$ProfileDocumentCopyWithImpl(this._self, this._then);

  final ProfileDocument _self;
  final $Res Function(ProfileDocument) _then;

/// Create a copy of ProfileDocument
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? displayName = null,Object? bio = null,Object? avatarPath = freezed,}) {
  return _then(ProfileDocument(
displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,bio: null == bio ? _self.bio : bio // ignore: cast_nullable_to_non_nullable
as String,avatarPath: freezed == avatarPath ? _self.avatarPath : avatarPath // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ProfileDocument].
extension ProfileDocumentPatterns on ProfileDocument {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ProfileDocument value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ProfileDocument() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ProfileDocument value)  $default,){
final _that = this;
switch (_that) {
case _ProfileDocument():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ProfileDocument value)?  $default,){
final _that = this;
switch (_that) {
case _ProfileDocument() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String displayName,  String bio,  String? avatarPath)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ProfileDocument() when $default != null:
return $default(_that.displayName,_that.bio,_that.avatarPath);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String displayName,  String bio,  String? avatarPath)  $default,) {final _that = this;
switch (_that) {
case _ProfileDocument():
return $default(_that.displayName,_that.bio,_that.avatarPath);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String displayName,  String bio,  String? avatarPath)?  $default,) {final _that = this;
switch (_that) {
case _ProfileDocument() when $default != null:
return $default(_that.displayName,_that.bio,_that.avatarPath);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ProfileDocument extends ProfileDocument {
  const _ProfileDocument({required this.displayName, required this.bio, this.avatarPath}): super._();
  factory _ProfileDocument.fromJson(Map<String, dynamic> json) => _$ProfileDocumentFromJson(json);

@override final  String displayName;
@override final  String bio;
@override final  String? avatarPath;

/// Create a copy of ProfileDocument
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProfileDocumentCopyWith<_ProfileDocument> get copyWith => __$ProfileDocumentCopyWithImpl<_ProfileDocument>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ProfileDocumentToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProfileDocument&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.bio, bio) || other.bio == bio)&&(identical(other.avatarPath, avatarPath) || other.avatarPath == avatarPath));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,displayName,bio,avatarPath);
}

@override
String toString() {
    return 'ProfileDocument(displayName: $displayName, bio: $bio, avatarPath: $avatarPath)';
}


}

/// @nodoc
abstract mixin class _$ProfileDocumentCopyWith<$Res> implements $ProfileDocumentCopyWith<$Res> {
  factory _$ProfileDocumentCopyWith(_ProfileDocument value, $Res Function(_ProfileDocument) _then) = __$ProfileDocumentCopyWithImpl;
@override @useResult
$Res call({
 String displayName, String bio, String? avatarPath
});




}
/// @nodoc
class __$ProfileDocumentCopyWithImpl<$Res>
    implements _$ProfileDocumentCopyWith<$Res> {
  __$ProfileDocumentCopyWithImpl(this._self, this._then);

  final _ProfileDocument _self;
  final $Res Function(_ProfileDocument) _then;

/// Create a copy of ProfileDocument
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? displayName = null,Object? bio = null,Object? avatarPath = freezed,}) {
  return _then(_ProfileDocument(
displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,bio: null == bio ? _self.bio : bio // ignore: cast_nullable_to_non_nullable
as String,avatarPath: freezed == avatarPath ? _self.avatarPath : avatarPath // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
