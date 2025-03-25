import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/screens/tabs/tabs_screen.dart';
import 'package:zemen/screens/auth/login_screen.dart';
import 'package:zemen/screens/auth/register_screen.dart';
import 'package:zemen/screens/auth/forgot_password_screen.dart';
import 'package:zemen/screens/shared/product_detail_screen.dart';
import 'package:zemen/screens/checkout/checkout_screen.dart';
import 'package:zemen/screens/onboarding/onboarding_screen.dart';
import 'package:zemen/providers/auth_provider.dart';
import 'package:zemen/providers/cart_provider.dart';
import 'package:zemen/providers/wishlist_provider.dart';
import 'package:zemen/providers/order_history_provider.dart';
import 'package:zemen/constants/theme.dart';
import 'firebase_options.dart';
import 'package:zemen/screens/tabs/featured_products_screen.dart';
import 'package:zemen/screens/tabs/recommended_products_screen.dart';
import 'package:zemen/screens/tabs/trending_products_screen.dart';
import 'package:zemen/screens/tabs/new_arrivals_screen.dart';
import 'package:zemen/screens/tabs/flash_sales_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(ProviderScope(child: MyApp()));
}

final _router = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => OnboardingScreen(),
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
      path: '/forgot-password',
      builder: (context, state) => ForgotPasswordScreen(),
    ),
    GoRoute(
      path: '/',
      builder: (context, state) => TabsScreen(),
    ),
    GoRoute(
      path: '/product/:id',
      builder: (context, state) {
        final productId = state.pathParameters['id']!;
        return ProductDetailScreen(productId: productId);
      },
    ),
    GoRoute(
      path: '/checkout',
      builder: (context, state) => CheckoutScreen(),
    ),
    // Consolidated product-related routes into a single GoRoute.
    GoRoute(
      path: '/products',
      builder: (context, state) {
        final subPath = state.uri.queryParameters['type'];
        switch (subPath) {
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
            return TabsScreen();
        }
      },
    ),
  ],
);

class MyApp extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDarkMode = ref.watch(themeProvider);
    
    return MaterialApp.router(
      title: 'Zemen',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      routerConfig: _router,
    );
  }
}
