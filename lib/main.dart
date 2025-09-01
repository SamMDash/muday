import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/design/app_design_system.dart';
import 'features/shell/presentation/screens/tabs_screen.dart'; // Updated import path
import 'features/auth/presentation/screens/edit_profile_screen.dart';
import 'features/auth/presentation/screens/change_password_screen.dart';
import 'features/auth/presentation/screens/email_verification_screen.dart';
import 'features/auth/presentation/screens/forgot_password_screen.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/auth/presentation/screens/register_screen.dart';
import 'app/theme/theme_provider.dart';
import 'features/auth/services/auth_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'features/products/presentation/screens/search_screen.dart';
import 'features/admin/presentation/screens/admin_dashboard_screen.dart';
import 'features/checkout/presentation/screens/guest_checkout_screen.dart';
import 'features/checkout/presentation/screens/shipping_address_screen.dart';
import 'features/checkout/presentation/screens/payment_method_screen.dart';
import 'features/checkout/presentation/screens/order_review_screen.dart';
import 'features/checkout/presentation/screens/order_success_screen.dart';
import 'features/orders/presentation/screens/order_details_screen.dart'; // Updated import path
import 'features/orders/presentation/screens/order_history_screen.dart'; // Updated import path
import 'features/orders/presentation/screens/order_tracking_screen.dart';
import 'features/products/presentation/screens/product_detail_screen/product_detail_screen.dart'; // Corrected import for ProductDetailScreen
import 'features/products/presentation/screens/manage_products_screen.dart'; // Added import for ManageProductsScreen
import 'features/products/presentation/screens/add_product_screen.dart'; // Main add product screen with enhanced attributes
import 'features/profile/presentation/screens/country_region_screen.dart'; // Added import for CountryRegionScreen
import 'features/profile/presentation/screens/settings_screen.dart'; // Added import for SettingsScreen
import 'features/profile/presentation/screens/my_info_screen.dart'; // Added import for MyInfoScreen
import 'features/profile/presentation/screens/reset_password_screen.dart'; // Added import for ResetPasswordScreen
import 'features/profile/presentation/screens/add_new_address_screen.dart'; // Added import for AddNewAddressScreen
import 'features/products/utils/product_notification_helper.dart'; // Added for notifications
import 'features/orders/services/order_notification_service.dart'; // Added for order notification
// Import new feature screens
import 'features/help/presentation/screens/faq_screen.dart';
import 'features/help/presentation/screens/customer_support_chat_screen.dart';
import 'features/help/presentation/screens/terms_of_service_screen.dart';
import 'features/help/presentation/screens/privacy_policy_screen.dart';
import 'features/profile/presentation/screens/language_selection_screen.dart';
import 'features/profile/presentation/screens/currency_selection_screen.dart';
import 'features/cart/presentation/screens/coupons_screen.dart';

// Import new services
import 'core/services/currency_service.dart';
import 'core/services/coupon_service.dart';
import 'dart:developer';
import 'package:flutter/foundation.dart' show kIsWeb, kDebugMode;
import 'firebase_options.dart';
import 'package:path_provider/path_provider.dart' as path_provider;
import 'features/notifications/presentation/screens/notifications_screen.dart';
import 'features/notifications/presentation/screens/push_notifications_screen.dart'; // Added import for PushNotificationsScreen
import 'features/notifications/presentation/screens/notify_me_list_screen.dart'; // Added import for NotifyMeListScreen
import 'features/profile/presentation/screens/gift_cards_screen.dart'; // Added import for GiftCardsScreen
import 'features/help/presentation/screens/help_center_screen.dart';
import 'core/services/backend_integration_manager.dart'; // Added import for BackendIntegrationManager

// Create a global ProviderContainer to persist state during hot reloads
final providerContainer = ProviderContainer();

/// Configure silent logging to reduce console noise
void _configureSilentLogging() {
  if (kDebugMode) {
    // Override debugPrint to filter out verbose logger output
    final originalDebugPrint = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {
      // Filter out the specific verbose logs that are cluttering the console
      if (message != null) {
        // Skip GSI_LOGGER messages
        if (message.contains('[GSI_LOGGER]')) return;
        
        // Skip the extremely verbose logger box output
        if (message.contains('┌───────────────────') || 
            message.contains('├┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄') ||
            message.contains('└───────────────────')) {
          return;
        }
            
        // Skip verbose product loading logs
        if (message.contains('💡 Loading products for user') ||
            message.contains('💡 User is admin') ||
            message.contains('💡 Filter parameters') ||
            message.contains('💡 API result keys') ||
            message.contains('💡 Total products received') ||
            message.contains('💡 Parsed') ||
            message.contains('💡 Product:') ||
            message.contains('💡 Showing all') ||
            message.contains('💡 Product cache cleared') ||
            message.contains('💡 Scheduling token refresh') ||
            message.contains('💡 Analytics error') ||
            message.contains('🐛 Scheduling token refresh') ||
            message.contains('🐛 Analytics error')) {
          return;
        }
      }
      
      // Allow other debug messages through
      originalDebugPrint(message, wrapWidth: wrapWidth);
    };
    
    log('🔇 Verbose logging filtered - only important messages will show');
  }
}

void main() async {
  // Ensure Flutter is initialized
  WidgetsFlutterBinding.ensureInitialized();
  
  // IMMEDIATE FIX: Disable verbose logging
  _configureSilentLogging();
  
    // Initialize path_provider for persistent storage
  if (!kIsWeb) {
    try {
      await path_provider.getApplicationDocumentsDirectory();
      log('Path provider initialized successfully');
    } catch (e) {
      log('Error initializing path_provider: $e');
      // This is not a critical error, continue with app initialization
    }
  }
    // Initialize Firebase with proper error handling
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    log('Firebase initialized successfully');
  } catch (e, stackTrace) {
    log('Error initializing Firebase: $e');
    log('Stack trace: $stackTrace');
    log('Continuing without Firebase initialization');
  }
  
  // Initialize notifications
  try {
    await ProductNotificationHelper.init();
    log('Product notifications initialized successfully');
    
    // Initialize order notification service
    final orderNotificationService = OrderNotificationService();
    await orderNotificationService.initialize();
    log('Order notifications initialized successfully');
  } catch (e) {
    log('Error initializing notifications: $e');
  }

  // Initialize Backend Integration Manager
  try {
    final backendIntegrationManager = BackendIntegrationManager.instance;
    await backendIntegrationManager.initialize();
    log('Backend Integration Manager initialized successfully');
  } catch (e) {
    log('Error initializing Backend Integration Manager: $e');
    // Continue without backend integration - app should still work with REST API only
  }
    log('Continuing without notifications');
  }
  
  // Initialize additional services
  try {
    await CurrencyService().initialize();
    await CouponService().initialize();
    log('Additional services initialized successfully');
  } catch (e) {
    log('Error initializing additional services: $e');
    log('Continuing without additional services');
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
  } catch (e, stackTrace) {
    log('Error initializing authentication: $e');
    log('Stack trace: $stackTrace');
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
      ),      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) {
          final email = state.extra as String?;
          return LoginScreen(initialEmail: email);
        },
      ),
      GoRoute(
        path: '/register',
        name: 'register',
        builder: (context, state) {
          final email = state.extra as String?;
          return RegisterScreen(initialEmail: email);
        },
      ),
      GoRoute(
        path: '/verify-email',
        name: 'verifyEmail',
        builder: (context, state) {
          final email = state.extra as String? ?? '';
          return EmailVerificationScreen(email: email);
        },
      ),
      GoRoute(
        path: '/forgot-password',
        name: 'forgotPassword',
        builder: (context, state) {
          return ForgotPasswordScreen();
        },
      ),
      GoRoute(
        path: '/change-password',
        name: 'changePassword',
        builder: (context, state) {
          return ChangePasswordScreen();
        },
      ),
      GoRoute(
        path: '/edit-profile',
        name: 'editProfile',
        builder: (context, state) {
          return EditProfileScreen();
        },
      ),
      // Search route
      GoRoute(
        path: '/search',
        name: 'search',
        builder: (context, state) {
          // Updated to access query parameters correctly
          final query = state.uri.queryParameters['q'];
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
        name: 'products',        builder: (context, state) {
          final type = state.pathParameters['type'];
          switch (type) {
            case 'new-arrivals':
              // Temporary placeholder for missing screens
              return Scaffold(
                appBar: AppBar(title: Text('New Arrivals')),
                body: Center(child: Text('New Arrivals Screen - Coming Soon')),
              );
            case 'flash-sales':
              // Temporary placeholder for missing screens
              return Scaffold(
                appBar: AppBar(title: Text('Flash Sales')),
                body: Center(child: Text('Flash Sales Screen - Coming Soon')),
              );
            default:
              return Scaffold(
                appBar: AppBar(title: Text('Products')),
                body: Center(child: Text('Unknown product type: $type')),
              );
          }
        },
      ),      // Product Detail Route
      GoRoute(
        path: '/product/:id',
        name: 'productDetail',
        builder: (context, state) {
          final productId = state.pathParameters['id']!;
          return ProductDetailScreen(productId: productId);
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
          return OrderDetailsScreen(orderId: orderId); // Updated class reference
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
        path: '/checkout/guest',
        name: 'guestCheckout',
        builder: (context, state) => const GuestCheckoutScreen(),
      ),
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
          final orderId = state.uri.queryParameters['orderId'];
          return OrderSuccessScreen(orderId: orderId);
        },
      ),      // Product Management Routes
      GoRoute(
        path: '/manage/products',
        name: 'manageProducts',        builder: (context, state) => const ManageProductsScreen(),
      ),      GoRoute(
        path: '/add-product',
        name: 'addProduct',
        builder: (context, state) => const AddProductScreen(),
      ),
      // Profile Related Routes
      GoRoute(
        path: '/settings',
        name: 'settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/my-info',
        name: 'myInfo',
        builder: (context, state) => const MyInfoScreen(),
      ),      GoRoute(
        path: '/reset-password',
        name: 'resetPassword',
        builder: (context, state) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: '/add-new-address',
        name: 'addNewAddress',
        builder: (context, state) => const AddNewAddressScreen(),
      ),
      GoRoute(
        path: '/country-region',
        name: 'countryRegion',
        builder: (context, state) => const CountryRegionScreen(),
      ),
      // Notifications Route
      GoRoute(
        path: '/notifications',
        name: 'notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      // Push Notifications Route
      GoRoute(
        path: '/push-notifications',
        name: 'pushNotifications',
        builder: (context, state) => const PushNotificationsScreen(),
      ),
      // Notify Me List Route
      GoRoute(
        path: '/notify-me-list',
        name: 'notifyMeList',
        builder: (context, state) => const NotifyMeListScreen(),
      ),
      // Gift Cards Route
      GoRoute(
        path: '/gift-cards',
        name: 'giftCards',
        builder: (context, state) => const GiftCardsScreen(),
      ),
      // Help Center Route
      GoRoute(
        path: '/help-center',
        name: 'helpCenter',
        builder: (context, state) => const HelpCenterScreen(),
      ),
      
      // New Feature Routes
      // FAQ Route
      GoRoute(
        path: '/faq',
        name: 'faq',
        builder: (context, state) => const FAQScreen(),
      ),
      // Customer Support Chat Route
      GoRoute(
        path: '/customer-support-chat',
        name: 'customerSupportChat',
        builder: (context, state) => const CustomerSupportChatScreen(),
      ),
      // Terms of Service Route
      GoRoute(
        path: '/terms-of-service',
        name: 'termsOfService',
        builder: (context, state) => const TermsOfServiceScreen(),
      ),
      // Privacy Policy Route
      GoRoute(
        path: '/privacy-policy',
        name: 'privacyPolicy',
        builder: (context, state) => const PrivacyPolicyScreen(),
      ),
      // Language Selection Route
      GoRoute(
        path: '/language-selection',
        name: 'languageSelection',
        builder: (context, state) => const LanguageSelectionScreen(),
      ),
      // Currency Selection Route
      GoRoute(
        path: '/currency-selection',
        name: 'currencySelection',
        builder: (context, state) => const CurrencySelectionScreen(),
      ),
      // Coupons Route
      GoRoute(
        path: '/coupons',
        name: 'coupons',
        builder: (context, state) => const CouponsScreen(),
      ),
    ],
  );
});

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDarkMode = ref.watch(themeProvider);    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Zemen',
      theme: AppDesignSystem.lightTheme,
      darkTheme: AppDesignSystem.darkTheme,
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      routerConfig: router,
    );
  }
}
