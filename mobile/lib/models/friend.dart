class Friend {
  final int id;
  final String username;
  final String friendCode;
  final String? avatarUrl;
  final int capturedCount;
  final String? latestAnimalName;

  Friend({
    required this.id,
    required this.username,
    required this.friendCode,
    this.avatarUrl,
    required this.capturedCount,
    this.latestAnimalName,
  });

  factory Friend.fromJson(Map<String, dynamic> json) {
    return Friend(
      id: json['id'] as int,
      username: json['username'] as String,
      friendCode: json['friendCode'] as String,
      avatarUrl: json['avatarUrl'] as String?,
      capturedCount: json['capturedCount'] as int? ?? 0,
      latestAnimalName: json['latestAnimalName'] as String?,
    );
  }
}

class UserSearchResult {
  final int id;
  final String username;
  final String? avatarUrl;
  final String friendCode;
  final bool alreadyFriend;

  UserSearchResult({
    required this.id,
    required this.username,
    this.avatarUrl,
    required this.friendCode,
    required this.alreadyFriend,
  });

  factory UserSearchResult.fromJson(Map<String, dynamic> json) {
    return UserSearchResult(
      id: json['id'] as int,
      username: json['username'] as String,
      avatarUrl: json['avatarUrl'] as String?,
      friendCode: json['friendCode'] as String,
      alreadyFriend: json['alreadyFriend'] as bool? ?? false,
    );
  }
}
