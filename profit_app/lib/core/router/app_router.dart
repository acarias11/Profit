import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/transaction_model.dart';
import '../../data/providers/auth_providers.dart';
import '../../features/auth/auth_page.dart';
import '../../features/ai_entry/ai_entry_page.dart';
import '../../features/ai_entry/ocr_scan_page.dart';
import '../../features/expenses/expenses_page.dart';
import '../../features/home/home_page.dart';
import '../../features/onboarding/onboarding_page.dart';
import '../../features/profile/profile_page.dart';
import '../../features/savings/savings_page.dart';
import '../../features/splash/splash_page.dart';
import '../../features/subscriptions/add_subscription_page.dart';
import '../../features/subscriptions/subscriptions_page.dart';
import '../../features/transactions/add_transaction_page.dart';
import '../widgets/app_shell.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

class RouterNotifier extends ChangeNotifier {
  final Ref _ref;

  RouterNotifier(this._ref) {
    _ref.listen(authStateProvider, (_, __) => notifyListeners());
    _ref.listen(userProfileProvider, (_, __) => notifyListeners());
  }

  String? redirect(BuildContext context, GoRouterState state) {
    final authAsync = _ref.read(authStateProvider);
    final profileAsync = _ref.read(userProfileProvider);

    final isLoadingAuth = authAsync.isLoading;
    final user = authAsync.valueOrNull;

    final loc = state.matchedLocation;
    final isGoingToSplash = loc == '/splash';
    final isGoingToAuth = loc == '/auth';
    final isGoingToOnboarding = loc == '/onboarding';

    // 1. Estado inicial de carga de autenticación
    if (isLoadingAuth) {
      return isGoingToSplash ? null : '/splash';
    }

    // 2. Si no hay usuario autenticado -> forzar a /auth
    if (user == null) {
      return isGoingToAuth ? null : '/auth';
    }

    // 3. Usuario autenticado: verificar estado del perfil y onboarding
    if (profileAsync.isLoading) {
      return isGoingToSplash ? null : '/splash';
    }

    final profile = profileAsync.valueOrNull;
    final onboardingDone = profile?.onboardingDone ?? false;

    // Si aún no completa onboarding -> ir a /onboarding
    if (!onboardingDone) {
      return isGoingToOnboarding ? null : '/onboarding';
    }

    // 4. Si ya está autenticado y con onboarding listo, no debe estar en /auth, /splash o /onboarding
    if (isGoingToAuth || isGoingToSplash || isGoingToOnboarding) {
      return '/home';
    }

    return null; // Permitir navegación normal
  }
}

final routerNotifierProvider = Provider<RouterNotifier>((ref) {
  return RouterNotifier(ref);
});

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = ref.watch(routerNotifierProvider);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: notifier,
    redirect: notifier.redirect,
    routes: [
      GoRoute(path: '/splash', builder: (context, state) => const SplashPage()),
      GoRoute(path: '/auth', builder: (context, state) => const AuthPage()),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingPage(),
      ),
      GoRoute(
        path: '/add-transaction',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final existingTx = state.extra is TransactionModel
              ? state.extra as TransactionModel
              : null;
          final type = state.uri.queryParameters['type'] ??
              existingTx?.type ??
              'expense';
          return AddTransactionPage(
            initialType: type,
            existingTx: existingTx,
          );
        },
      ),
      GoRoute(
        path: '/add-subscription',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const AddSubscriptionPage(),
      ),
      GoRoute(
        path: '/ai-entry',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const AIEntryPage(),
      ),
      GoRoute(
        path: '/ocr-scan',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const OcrScanPage(),
      ),
      GoRoute(
        path: '/ai-confirmation',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          // Esta ruta se usa principalmente desde AIEntryPage mediante Navigator.push,
          // pero la dejamos registrada por si se necesita navegar directamente.
          return const AIEntryPage();
        },
      ),
      GoRoute(
        path: '/settings',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ProfilePage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/expenses',
                builder: (context, state) => const ExpensesPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/savings',
                builder: (context, state) => const SavingsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/subscriptions',
                builder: (context, state) => const SubscriptionsPage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
