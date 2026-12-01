class UserProfile {
  final String username;
  final String? avatarUrl;
  final String? country;
  final String friendCode;
  final String language;

  UserProfile({
    required this.username,
    this.avatarUrl,
    this.country,
    required this.friendCode,
    this.language = 'fr',
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      username: json['username'] as String,
      avatarUrl: json['avatarUrl'] as String?,
      country: json['country'] as String?,
      friendCode: json['friendCode'] as String,
      language: json['language'] as String? ?? 'fr',
    );
  }
}
