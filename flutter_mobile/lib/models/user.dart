import 'package:json_annotation/json_annotation.dart';

part 'user.g.dart';

@JsonSerializable()
class User {
  final int id;
  final String email;
  final String displayName;
  final int ecoPoints;
  
  // 1. ADD THE NEW FIELD
  // The backend will provide this value. It defaults to 0 if not provided.
  @JsonKey(defaultValue: 0)
  final int reportCount;

  final DateTime? createdAt;

  User({
    required this.id,
    required this.email,
    required this.displayName,
    required this.ecoPoints,
    required this.reportCount, // 2. ADD THE FIELD TO THE CONSTRUCTOR
    this.createdAt,
  });

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);
  Map<String, dynamic> toJson() => _$UserToJson(this);
}

@JsonSerializable()
class LeaderboardUser {
  final int id;
  final String displayName;
  final int ecoPoints;

  LeaderboardUser({
    required this.id,
    required this.displayName,
    required this.ecoPoints,
  });

  factory LeaderboardUser.fromJson(Map<String, dynamic> json) => _$LeaderboardUserFromJson(json);
  Map<String, dynamic> toJson() => _$LeaderboardUserToJson(this);
}