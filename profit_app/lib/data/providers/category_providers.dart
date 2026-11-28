import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/category_model.dart';
import '../models/context_model.dart';
import '../repositories/category_repository.dart';
import '../repositories/context_repository.dart';
import 'auth_providers.dart';

final categoryRepositoryProvider = Provider<CategoryRepository>((_) {
  return CategoryRepository.instance;
});

final contextRepositoryProvider = Provider<ContextRepository>((_) {
  return ContextRepository.instance;
});

/// Stream de categorías del usuario actual. Siembra las categorías por defecto en el primer acceso.
final categoriesStreamProvider = StreamProvider<List<CategoryModel>>((ref) async* {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) {
    yield [];
    return;
  }

  final repo = ref.read(categoryRepositoryProvider);
  await repo.seedDefaultsIfNeeded(user.uid);
  yield* repo.watchCategories(user.uid);
});

/// Stream de contextos del usuario actual (Personal, Amigos, etc.).
final contextsStreamProvider = StreamProvider<List<ContextModel>>((ref) async* {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) {
    yield [];
    return;
  }

  final repo = ref.read(contextRepositoryProvider);
  await repo.seedDefaultsIfNeeded(user.uid);
  yield* repo.watchContexts(user.uid);
});
