import 'package:go_router/go_router.dart';

import 'providers/auth_provider.dart';

import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/auth/splash_screen.dart';
import '../screens/home_screen.dart';
import '../screens/admin_home_screen.dart';
import 'screens/cargo_detail_screen.dart';

GoRouter createRouter(AuthProvider auth) {
  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: auth,
    redirect: (context, state) {
      final location = state.uri.path;

      final isAuthPage = location == '/login' || location == '/register';

      // Restore Firebase session.
      if (auth.isRestoring) {
        return location == '/splash' ? null : '/splash';
      }

      // Unauthenticated user.
      if (!auth.isLoggedIn) {
        return isAuthPage ? null : '/login';
      }

      // Determine home page based on role.
      final home = auth.isAdmin ? '/admin' : '/customer';

      // Authenticated users cannot visit auth pages.
      if (isAuthPage || location == '/splash') {
        return home;
      }

      // Protect admin routes.
      if (location.startsWith('/admin') && !auth.isAdmin) {
        return '/customer';
      }

      // Protect customer routes.
      if (location.startsWith('/customer') && auth.isAdmin) {
        return '/admin';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/customer',
        builder: (context, state) => const HomeScreen(),
        routes: [
          GoRoute(
            path: 'cargo/:trckCode',
            builder: (context, state) => CargoDetailScreen(
              trckCode: state.pathParameters['trckCode']!,
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) => const AdminHomeScreen(),
        routes: [
          GoRoute(
            path: 'cargo/:trckCode',
            builder: (context, state) => CargoDetailScreen(
              trckCode: state.pathParameters['trckCode']!,
            ),
          ),
        ],
      ),
    ],
  );
}
