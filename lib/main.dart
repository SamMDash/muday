import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'screens/tabs/tabs_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'providers/theme_provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/products/trending_products_screen.dart';
import 'screens/products/recommended_products_screen.dart';
import 'screens/products/new_arrivals_screen.dart';
import 'screens/products/flash_sales_screen.dart';
import 'screens/products/featured_products_screen.dart';
import 'dart:developer';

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
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDarkMode = ref.watch(themeProvider);

    final router = GoRouter(
      initialLocation: '/',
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
