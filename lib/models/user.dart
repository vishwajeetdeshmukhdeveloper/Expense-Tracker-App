import 'package:equatable/equatable.dart';

/// App user model
class AppUser extends Equatable {
  final String uid;
  final String email;
  final String? displayName;
  final String? photoUrl;
  final String currency;
  final bool isDarkMode;
  final DateTime createdAt;

  const AppUser({
    required this.uid,
    required this.email,
    this.displayName,
    this.photoUrl,
    this.currency = 'USD',
    this.isDarkMode = false,
    required this.createdAt,
  });

  String get initials {
    if (displayName != null && displayName!.isNotEmpty) {
      final parts = displayName!.split(' ');
      if (parts.length >= 2) {
        return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
      }
      return displayName![0].toUpperCase();
    }
    return email[0].toUpperCase();
  }

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'email': email,
        'displayName': displayName,
        'photoUrl': photoUrl,
        'currency': currency,
        'isDarkMode': isDarkMode ? 1 : 0,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AppUser.fromMap(Map<String, dynamic> map) => AppUser(
        uid: map['uid'] as String,
        email: map['email'] as String,
        displayName: map['displayName'] as String?,
        photoUrl: map['photoUrl'] as String?,
        currency: map['currency'] as String? ?? 'USD',
        isDarkMode: (map['isDarkMode'] as int?) == 1,
        createdAt: DateTime.parse(map['createdAt'] as String),
      );

  AppUser copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? photoUrl,
    String? currency,
    bool? isDarkMode,
    DateTime? createdAt,
  }) =>
      AppUser(
        uid: uid ?? this.uid,
        email: email ?? this.email,
        displayName: displayName ?? this.displayName,
        photoUrl: photoUrl ?? this.photoUrl,
        currency: currency ?? this.currency,
        isDarkMode: isDarkMode ?? this.isDarkMode,
        createdAt: createdAt ?? this.createdAt,
      );

  @override
  List<Object?> get props => [uid, email, displayName, currency];
}
