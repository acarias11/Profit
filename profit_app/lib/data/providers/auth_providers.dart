import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_profile.dart';
import '../repositories/user_repository.dart';
import '../services/auth_service.dart';

// ─── Servicios ───────────────────────────────────────────────────────────────

final authServiceProvider = Provider<AuthService>(
  (_) => AuthService.instance,
);

final userRepositoryProvider = Provider<UserRepository>(
  (_) => UserRepository.instance,
);

// ─── Auth state ──────────────────────────────────────────────────────────────

/// Stream del usuario de Firebase (null = no autenticado).
final authStateProvider = StreamProvider<User?>(
  (ref) => ref.read(authServiceProvider).authStateChanges,
);

// ─── Perfil de usuario ───────────────────────────────────────────────────────

/// Stream del documento users/{uid}. Null si no hay sesión o doc inexistente.
final userProfileProvider = StreamProvider<UserProfile?>((ref) {
  final authAsync = ref.watch(authStateProvider);
  final user = authAsync.valueOrNull;
  if (user == null) return Stream.value(null);
  return ref.read(userRepositoryProvider).watchUser(user.uid);
});
