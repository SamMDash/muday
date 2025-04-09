import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'screens/tabs/tabs_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'providers/theme_provider.dart';
import 'services/authentication/core/auth_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/products/trending_products_screen.dart';
import 'screens/products/recommended_products_screen.dart';
import 'screens/products/new_arrivals_screen.dart';
import 'screens/products/flash_sales_screen.dart';
import 'screens/products/featured_products_screen.dart';
import 'screens/products/search_screen.dart';
import 'screens/admin/admin_dashboard_screen.dart';
import 'screens/checkout/shipping_address_screen.dart';
import 'screens/checkout/payment_method_screen.dart';
import 'screens/checkout/order_review_screen.dart';
import 'screens/checkout/order_success_screen.dart';
import 'screens/order/order_detail_screen.dart';
import 'screens/tabs/history_screen/order_history_screen.dart';
import 'screens/orders/order_tracking_screen.dart';
import 'dart:developer';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'firebase_options.dart';
import 'package:path_provider/path_provider.dart' as path_provider;

// Forward declare Firebase imports to be loaded lazily
import 'package:firebase_core/firebase_core.dart' deferred as firebase_core;

// Create a global ProviderContainer to persist state during hot reloads
final providerContainer = ProviderContainer();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize path_provider for persistent storage
  if (!kIsWeb) {
    try {
      await path_provider.getApplicationDocumentsDirectory();
      log('Path provider initialized successfully');
    } catch (e) {
      log('Error initializing path_provider: $e');
    }
  }
  
  // Initialize Firebase only when needed, with lazy loading for web
  if (!kIsWeb) {
    // For mobile platforms, initialize immediately
    try {
      await _initializeFirebase();
      log('Firebase initialized successfully');
    } catch (e) {
      log('Error initializing Firebase: $e');
      log('Continuing without Firebase initialization');
    }
  } else {
    // For web, we'll initialize later when needed
    log('Running on web - Firebase will be initialized when needed');
  }
  
  // Initialize authentication state explicitly before rendering the app
  await _preloadAuthState();
  
  runApp(
    ProviderScope(
      child: MyApp(),
    ),
  );
}

// Function to preload authentication state
Future<void> _preloadAuthState() async {
  log('Preloading authentication state...');
  
  try {
    // Use the provider container to read the auth service provider
    // This will trigger the auth service initialization
    providerContainer.read(authServiceProvider.notifier);
    
    log('Authentication state initialized');
  } catch (e) {
    log('Error initializing authentication: $e');
  }
}

// Function to initialize Firebase that can be called lazily
Future<void> _initializeFirebase() async {
  if (kIsWeb) {
    // Load the deferred library first
    await firebase_core.loadLibrary();
    await firebase_core.Firebase.initializeApp(
      options: DefaultFirebaseOptions.web,
    );
  } else {
    // For non-web platforms
    await Firebase.initializeApp();
  }
}

// Function to be called when Firebase services are needed
Future<void> initializeFirebaseIfNeeded() async {
  if (kIsWeb) {
    try {
      await _initializeFirebase();
      log('Firebase lazily initialized for web');
    } catch (e) {
      log('Error lazily initializing Firebase: $e');
    }
  }
}

// Create a router provider to make the router accessible throughout the app
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        name: 'home',
        builder: (context, state) => TabsScreen(),
      ),
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        name: 'register',
        builder: (context, state) => RegisterScreen(),
      ),
      // Search route
      GoRoute(
        path: '/search',
        name: 'search',
        builder: (context, state) {
          // Updated to access query parameters correctly
          final query = state.queryParameters['q'];
          return SearchScreen(initialQuery: query);
        },
      ),
      // Admin routes
      GoRoute(
        path: '/admin/dashboard',
        name: 'adminDashboard',
        builder: (context, state) => AdminDashboardScreen(),
      ),
      GoRoute(
        path: '/products/:type',
        name: 'products',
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
      // Order Management Routes
      GoRoute(
        path: '/orders',
        name: 'orders',
        builder: (context, state) => const OrderHistoryScreen(),
      ),
      GoRoute(
        path: '/orders/:id',
        name: 'orderDetails',
        builder: (context, state) {
          final orderId = state.pathParameters['id']!;
          return OrderDetailScreen(orderId: orderId); // Provide the required orderId parameter
        },
      ),
      // Order Tracking Route
      GoRoute(
        path: '/orders/:id/track',
        name: 'orderTracking',
        builder: (context, state) {
          final orderId = state.pathParameters['id']!;
          return OrderTrackingScreen(orderId: orderId);
        },
      ),
      // Checkout Flow Routes
      GoRoute(
        path: '/checkout/shipping',
        name: 'shipping',
        builder: (context, state) => const ShippingAddressScreen(),
      ),
      GoRoute(
        path: '/checkout/payment',
        name: 'payment',
        builder: (context, state) => const PaymentMethodScreen(),
      ),
      GoRoute(
        path: '/checkout/review',
        name: 'review',
        builder: (context, state) => const OrderReviewScreen(),
      ),
      GoRoute(
        path: '/checkout/success',
        name: 'orderSuccess',
        builder: (context, state) {
          final orderId = state.queryParameters['orderId'];
          return OrderSuccessScreen(key: ValueKey(orderId));
        },
      ),
    ],
  );
});

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDarkMode = ref.watch(themeProvider);
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Zemen',
      theme: ThemeData(
        brightness: isDarkMode ? Brightness.dark : Brightness.light,
        primarySwatch: Colors.blue,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: isDarkMode ? Brightness.dark : Brightness.light,
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      routerConfig: router,
    );
  }
}
