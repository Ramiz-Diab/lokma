import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/providers.dart';
import 'core/theme.dart';
import 'data/models.dart';
import 'features/admin/admin_screen.dart';
import 'features/ai/ai_search_screen.dart';
import 'features/auth/login_screens.dart';
import 'features/customer/cart_screen.dart';
import 'features/customer/dish_screen.dart';
import 'features/customer/kitchen_screen.dart';
import 'features/customer/order_screens.dart';
import 'features/kitchen/dish_edit_screen.dart';
import 'features/orders/chat_screen.dart';
import 'features/kitchen/kitchen_setup_screen.dart';
import 'features/profile/onboarding_screen.dart';
import 'features/shell/home_shell.dart';
import 'l10n/app_localizations.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authStateProvider, (_, _) => refresh.value++);
  ref.listen(myProfileProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final signedIn = ref.read(sessionProvider) != null;
      final loc = state.matchedLocation;
      if (!signedIn && loc == '/onboarding') return '/login';
      if (signedIn) {
        // A new account (e.g. back from Google) has no name yet: onboarding
        // first. Skipped while the profile is (re)loading.
        final profile = ref.read(myProfileProvider);
        final needsOnboarding =
            !profile.isLoading &&
            profile.hasValue &&
            (profile.value == null || profile.value!.needsOnboarding);
        if (needsOnboarding && loc != '/onboarding') return '/onboarding';
        if (loc.startsWith('/login')) return '/';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (_, _) => const HomeShell()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(
        path: '/login/otp',
        builder: (_, state) => OtpScreen(email: state.extra as String? ?? ''),
      ),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(
        path: '/kitchen/setup',
        builder: (_, _) => const KitchenSetupScreen(),
      ),
      GoRoute(
        path: '/dish/:id',
        builder: (_, state) => DishScreen(
          dishId: state.pathParameters['id']!,
          initialDayOffset:
              int.tryParse(state.uri.queryParameters['day'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        path: '/kitchens/:id',
        builder: (_, state) =>
            KitchenScreen(kitchenId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/admin', builder: (_, _) => const AdminScreen()),
      GoRoute(path: '/cart', builder: (_, _) => const CartScreen()),
      GoRoute(
        path: '/search',
        builder: (_, state) =>
            AiSearchScreen(initialQuery: state.uri.queryParameters['q'] ?? ''),
      ),
      GoRoute(
        path: '/order/:id',
        builder: (_, state) =>
            OrderScreen(orderId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/order/:id/chat',
        builder: (_, state) => ChatScreen(
          orderId: state.pathParameters['id']!,
          title: state.extra as String? ?? '',
        ),
      ),
      GoRoute(
        path: '/kitchen/dish',
        builder: (_, state) => DishEditScreen(dish: state.extra as Dish?),
      ),
    ],
  );
});

class LokmaApp extends ConsumerWidget {
  const LokmaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: ref.watch(localeProvider),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: ref.watch(routerProvider),
    );
  }
}

/// Shown when the app was built without Firebase settings (env.json).
class ConfigErrorApp extends StatelessWidget {
  const ConfigErrorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: const Locale('ar'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                AppLocalizations.of(context).errConfig,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
