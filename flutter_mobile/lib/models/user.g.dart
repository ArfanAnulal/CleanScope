// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

User _$UserFromJson(Map<String, dynamic> json) => User(
      id: (json['id'] as num).toInt(),
      email: json['email'] as String,
      displayName: json['displayName'] as String,
      ecoPoints: (json['ecoPoints'] as num).toInt(),
      reportCount: (json['reportCount'] as num?)?.toInt() ?? 0,
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
    );

Map<String, dynamic> _$UserToJson(User instance) => <String, dynamic>{
      'id': instance.id,
      'email': instance.email,
      'displayName': instance.displayName,
      'ecoPoints': instance.ecoPoints,
      'reportCount': instance.reportCount,
      'createdAt': instance.createdAt?.toIso8601String(),
    };

LeaderboardUser _$LeaderboardUserFromJson(Map<String, dynamic> json) =>
    LeaderboardUser(
      id: (json['id'] as num).toInt(),
      displayName: json['displayName'] as String,
      ecoPoints: (json['ecoPoints'] as num).toInt(),
    );

Map<String, dynamic> _$LeaderboardUserToJson(LeaderboardUser instance) =>
    <String, dynamic>{
      'id': instance.id,
      'displayName': instance.displayName,
      'ecoPoints': instance.ecoPoints,
    };
