class UserProfile {
  final String username;
  final String bio;
  final String? avatarUrl;
  final String? country;
  final String friendCode;

  UserProfile({
    required this.username,
    required this.bio,
    this.avatarUrl,
    this.country,
    required this.friendCode,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      username: json['username'] as String,
      bio: json['bio'] as String? ?? '',
      avatarUrl: json['avatarUrl'] as String?,
      country: json['country'] as String?,
      friendCode: json['friendCode'] as String,
    );
  }
}
