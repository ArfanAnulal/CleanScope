import 'package:json_annotation/json_annotation.dart';

part 'user.g.dart';

@JsonSerializable()
class User {
  final int id;
  final String email;
  final String displayName;
  final int ecoPoints;
  final DateTime? createdAt;

  User({
    required this.id,
    required this.email,
    required this.displayName,
    required this.ecoPoints,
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