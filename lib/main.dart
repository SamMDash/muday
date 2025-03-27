import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'providers/cart_provider.dart';
import 'screens/tabs/tabs_screen.dart';
import 'screens/tabs/new_arrivals_screen.dart';
import 'screens/tabs/flash_sales_screen.dart';
import 'screens/tabs/featured_products_screen.dart';
import 'screens/tabs/recommended_products_screen.dart';
import 'screens/tabs/trending_products_screen.dart';
import 'providers/theme_provider.dart'; // Ensure themeProvider is imported

void main() {
  final GoRouter _router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => TabsScreen(),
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

  runApp(ProviderScope(child: MyApp(router: _router)));
}

class MyApp extends ConsumerWidget {
  final GoRouter router;

  const MyApp({required this.router, Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDarkMode = ref.watch(themeProvider);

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
