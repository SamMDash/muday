import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'providers/cart_provider.dart';
import 'providers/auth_provider.dart';
import 'screens/tabs/tabs_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'providers/theme_provider.dart';
import 'dart:developer';
import 'package:firebase_core/firebase_core.dart';
import 'screens/products/trending_products_screen.dart';
import 'screens/products/recommended_products_screen.dart';
import 'screens/products/new_arrivals_screen.dart';
import 'screens/products/flash_sales_screen.dart';
import 'screens/products/featured_products_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Try to initialize Firebase, but continue if it fails
  try {
    await Firebase.initializeApp();
    log('Firebase initialized successfully');
  } catch (e) {
    log('Error initializing Firebase: $e');
    log('Continuing without Firebase initialization');
  }
  
  runApp(ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final isDarkMode = ref.watch(themeProvider);

    final router = GoRouter(
      initialLocation: '/',
      // redirect: (context, state) {
      //   // Check if the user is authenticated for protected routes
      //   final isAuthenticated = authState.isAuthenticated;
      //   final isLoginRoute = state.matchedLocation == '/login';
      //   final isRegisterRoute = state.matchedLocation == '/register';

      //   // If not authenticated and not on auth routes, redirect to login
      //   if (!isAuthenticated && !isLoginRoute && !isRegisterRoute) {
      //     return '/login';
      //   }

      //   // If authenticated and on auth routes, redirect to home
      //   if (isAuthenticated && (isLoginRoute || isRegisterRoute)) {
      //     return '/';
      //   }

      //   // No redirect needed
      //   return null;
      // },
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => TabsScreen(),
        ),
        GoRoute(
          path: '/login',
          builder: (context, state) => LoginScreen(),
        ),
        GoRoute(
          path: '/register',
          builder: (context, state) => RegisterScreen(),
        ),
        GoRoute(
          path: '/products/:type',
          builder: (context, state) {
            final type = state.pathParameters['type'];
            switch (type) {
              case 'featured':
                return FeaturedProductsScreen();
              case 'recommended':
                return RecommendedProductsScreen();
              case 'trending':
                return TrendingProductsScreen();
              case 'new-arrivals':
                return NewArrivalsScreen();
              case 'flash-sales':
                return FlashSalesScreen();
              default:
                return Scaffold(
                  body: Center(child: Text('Unknown product type: $type')),
                );
            }
          },
        ),
      ],
    );

    return MaterialApp.router(
      title: 'Zemen',
      theme: ThemeData(
        brightness: isDarkMode ? Brightness.dark : Brightness.light,
        primarySwatch: Colors.blue,
      ),
      routerConfig: router,
    );
  }
}
