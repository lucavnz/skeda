import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'config/supabase_config.dart';
import 'config/theme.dart';
import 'screens/auth/login_screen.dart';
import 'screens/customer/home_screen.dart';
import 'screens/customer/card_detail_screen.dart';
import 'screens/merchant/create_store_screen.dart';
import 'screens/merchant/merchant_dashboard.dart';
import 'screens/merchant/scanner_screen.dart';
import 'screens/merchant/customers_screen.dart';
import 'screens/merchant/promotions_screen.dart';
import 'screens/profile/profile_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppTheme.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  // Initialize Supabase
  await SupabaseConfig.initialize();

  runApp(const ProviderScope(child: FidelioApp()));
}

/// A simple notifier that listens to auth state changes using ValueNotifier
class AuthNotifier extends ValueNotifier<bool> {
  AuthNotifier() : super(SupabaseConfig.client.auth.currentSession != null) {
    SupabaseConfig.client.auth.onAuthStateChange.listen((data) {
      value = data.session != null;
    });
  }

  bool get isLoggedIn => value;
}

// Using a basic Provider since ChangeNotifierProvider might not be available in 3.x
final _authNotifierProvider = Provider((ref) => AuthNotifier());

final _routerProvider = Provider<GoRouter>((ref) {
  final authNotifier = ref.watch(_authNotifierProvider);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: authNotifier,
    redirect: (context, state) {
      final isLoggedIn = authNotifier.isLoggedIn;
      final isOnLogin = state.matchedLocation == '/login';

      if (!isLoggedIn && !isOnLogin) {
        return '/login';
      }

      if (isLoggedIn && isOnLogin) {
        return '/';
      }

      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/card/:id',
        builder: (context, state) =>
            CardDetailScreen(cardId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/create-store',
        builder: (context, state) => const CreateStoreScreen(),
      ),
      GoRoute(
        path: '/merchant',
        builder: (context, state) => const MerchantDashboard(),
      ),
      GoRoute(
        path: '/merchant/scanner',
        builder: (context, state) => const ScannerScreen(),
      ),
      GoRoute(
        path: '/merchant/customers',
        builder: (context, state) => const CustomersScreen(),
      ),
      GoRoute(
        path: '/merchant/promotions',
        builder: (context, state) => const PromotionsScreen(),
      ),
    ],
  );
});

class FidelioApp extends ConsumerWidget {
  const FidelioApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(_routerProvider);

    return MaterialApp.router(
      title: 'Fidelio',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      routerConfig: router,
    );
  }
}
