import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Perfil del usuario en Firestore: users/{uid}
/// Campos exactos según Arquitectura_Firebase.md §3.1
class UserProfile {
  final String uid;
  final String displayName;
  final String? email;
  final String? photoUrl;
  final String baseCurrency;
  final String? secondaryCurrency;
  final String timezone;
  final int? workHoursPerWeek;
  final Map<String, dynamic> notificationPrefs;
  final String theme;
  final bool onboardingDone;
  final DateTime createdAt;

  const UserProfile({
    required this.uid,
    required this.displayName,
    this.email,
    this.photoUrl,
    required this.baseCurrency,
    this.secondaryCurrency,
    required this.timezone,
    this.workHoursPerWeek,
    required this.notificationPrefs,
    required this.theme,
    required this.onboardingDone,
    required this.createdAt,
  });

  factory UserProfile.fromFirestore(Map<String, dynamic> data, String uid) {
    return UserProfile(
      uid: uid,
      displayName: (data['displayName'] as String?) ?? '',
      email: data['email'] as String?,
      photoUrl: data['photoUrl'] as String?,
      baseCurrency: (data['baseCurrency'] as String?) ?? 'HNL',
      secondaryCurrency: data['secondaryCurrency'] as String?,
      timezone:
          (data['timezone'] as String?) ?? 'America/Tegucigalpa',
      workHoursPerWeek: data['workHoursPerWeek'] as int?,
      notificationPrefs: Map<String, dynamic>.from(
        (data['notificationPrefs'] as Map<String, dynamic>?) ??
            {'enabled': true, 'reminderHour': 9, 'defaultDaysBefore': 1},
      ),
      theme: (data['theme'] as String?) ?? 'dark',
      onboardingDone: (data['onboardingDone'] as bool?) ?? false,
      createdAt:
          (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'displayName': displayName,
      if (email != null) 'email': email,
      if (photoUrl != null) 'photoUrl': photoUrl,
      'baseCurrency': baseCurrency,
      if (secondaryCurrency != null) 'secondaryCurrency': secondaryCurrency,
      'timezone': timezone,
      if (workHoursPerWeek != null) 'workHoursPerWeek': workHoursPerWeek,
      'notificationPrefs': notificationPrefs,
      'theme': theme,
      'onboardingDone': onboardingDone,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Crea un perfil con valores por defecto para un usuario recién registrado.
  static UserProfile defaultFor(User firebaseUser) {
    return UserProfile(
      uid: firebaseUser.uid,
      displayName: firebaseUser.displayName ??
          firebaseUser.email?.split('@').first ??
          'Usuario',
      email: firebaseUser.email,
      photoUrl: firebaseUser.photoURL,
      baseCurrency: 'HNL',
      timezone: 'America/Tegucigalpa',
      notificationPrefs: {
        'enabled': true,
        'reminderHour': 9,
        'defaultDaysBefore': 1,
      },
      theme: 'dark',
      onboardingDone: false,
      createdAt: DateTime.now(),
    );
  }

  UserProfile copyWith({
    String? displayName,
    String? baseCurrency,
    String? secondaryCurrency,
    int? workHoursPerWeek,
    Map<String, dynamic>? notificationPrefs,
    String? theme,
    bool? onboardingDone,
  }) {
    return UserProfile(
      uid: uid,
      displayName: displayName ?? this.displayName,
      email: email,
      photoUrl: photoUrl,
      baseCurrency: baseCurrency ?? this.baseCurrency,
      secondaryCurrency: secondaryCurrency ?? this.secondaryCurrency,
      timezone: timezone,
      workHoursPerWeek: workHoursPerWeek ?? this.workHoursPerWeek,
      notificationPrefs: notificationPrefs ?? this.notificationPrefs,
      theme: theme ?? this.theme,
      onboardingDone: onboardingDone ?? this.onboardingDone,
      createdAt: createdAt,
    );
  }
}
