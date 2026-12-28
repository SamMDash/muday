import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:zemen/features/chat/data/models/chat_message.dart';
import 'core/design/app_design_system.dart';
import 'core/localization/app_localizations.dart';
import 'features/auth/presentation/screens/onboarding_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'features/shell/presentation/screens/tabs_screen.dart'; // Updated import path
import 'features/shell/presentation/widgets/website_frame.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/auth/presentation/screens/register_screen.dart';
import 'features/auth/presentation/screens/forgot_password_screen.dart';
import 'features/auth/presentation/screens/email_confirmation_screen.dart';
import 'features/auth/presentation/screens/registration_fee_screen.dart';
import 'features/auth/presentation/screens/seller_registration_screen.dart';
import 'app/theme/theme_provider.dart';
import 'core/services/security/screenshot_protection_service.dart';
import 'features/auth/services/auth_service.dart';
import 'features/auth/services/secure_supabase_local_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;
import 'features/products/presentation/screens/search_screen.dart';
import 'features/admin/presentation/screens/admin_user_management.dart';
import 'features/admin/presentation/screens/admin_seller_approvals_screen.dart';
import 'features/products/presentation/screens/product_detail_screen/product_detail_screen.dart'; // Corrected import for ProductDetailScreen
import 'features/chat/presentation/screens/product_chat_screen.dart';
import 'features/chat/presentation/screens/chat_inbox_screen.dart';
import 'features/products/presentation/screens/manage_products_screen.dart'; // Added import for ManageProductsScreen
import 'features/products/presentation/screens/add_product_screen.dart'; // Main add product screen with enhanced attributes
import 'features/shop/presentation/screens/product_grid_screen.dart';
import 'features/profile/presentation/screens/country_region_screen.dart'; // Added import for CountryRegionScreen
import 'features/profile/presentation/screens/settings_screen.dart'; // Added import for SettingsScreen
import 'features/moderation/presentation/screens/blocked_accounts_screen.dart';
import 'features/profile/presentation/screens/size_guide_screen.dart'; // Added import for SizeGuideScreen
import 'features/profile/presentation/screens/my_info_screen.dart'; // Added import for MyInfoScreen
import 'features/profile/presentation/screens/payment_methods_screen.dart';
import 'features/orders/presentation/screens/order_history_screen.dart';
import 'features/profile/presentation/screens/reset_password_screen.dart'; // Added import for ResetPasswordScreen
import 'features/profile/presentation/screens/add_new_address_screen.dart'; // Added import for AddNewAddressScreen
import 'features/profile/presentation/screens/admin_tools_screen.dart'; // Added import for AdminToolsScreen
import 'features/profile/presentation/screens/account_deletion_confirmation_screen.dart';
import 'features/profile/presentation/screens/saved_addresses_screen.dart'; // Added import for SavedAddressesScreen
import 'features/products/utils/product_notification_helper.dart'; // Added for notifications
import 'dart:developer';
import 'package:flutter/foundation.dart' show kIsWeb, kDebugMode;
import 'package:flutter_web_plugins/url_strategy.dart' show usePathUrlStrategy;
import 'package:path_provider/path_provider.dart' as path_provider;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'features/notifications/presentation/screens/notifications_screen.dart';
import 'core/constants/app_constants.dart';
import 'features/notifications/presentation/screens/push_notifications_screen.dart'; // Added import for PushNotificationsScreen
import 'features/notifications/presentation/screens/notify_me_list_screen.dart'; // Added import for NotifyMeListScreen
import 'features/profile/presentation/screens/gift_cards_screen.dart'; // Added import for GiftCardsScreen
import 'features/help/presentation/screens/help_center_screen.dart';
import 'shared/presentation/screens/legal_document_screen.dart';
import 'features/sellers/presentation/screens/seller_profile_screen.dart';
import 'features/sellers/presentation/screens/all_sellers_screen.dart';
import 'features/sellers/presentation/screens/seller_dashboard_screen.dart';
import 'features/sellers/presentation/screens/seller_orders_screen.dart';
import 'features/sellers/presentation/screens/seller_analytics_screen.dart';
import 'features/orders/presentation/screens/order_details_screen.dart';
import 'features/orders/presentation/screens/order_tracking_screen.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/core/persistence/image_cache_manager.dart';
import 'package:zemen/core/services/cache/cache_service.dart';
import 'package:zemen/core/services/database/database_service.dart';
import 'package:zemen/core/database/app_database.dart';
import 'package:zemen/core/sync/offline_first_initializer.dart';
import 'package:zemen/core/sync/sync_scheduler.dart';
import 'package:zemen/core/sync/background_sync_service.dart';
import 'shared/widgets/app_background.dart';

import 'core/services/data_preloader.dart'; // Added for background data preloading
import 'shared/providers/currency_provider.dart'; // Added for SharedPreferences provider initialization
import 'core/services/analytics/analytics_service.dart';
import 'core/services/crash/crash_reporting_service.dart';
import 'features/notifications/data/services/fcm_push_service.dart';

// ProviderContainer will be created at app launch so preload runs in same container

// Global SharedPreferences instance (initialized in _initializeApp)
late SharedPreferences _globalSharedPreferences;

const String _productCacheSchemaVersion = 'supabase-products-v1';
const String _productCacheSchemaVersionKey = 'product_cache_schema_version';

// Helper functions to reduce complexity in logging filter
bool _isLoggerBoxOutput(String message) {
  return message.contains('┌───────────────────') ||
      message.contains('├┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄') ||
      message.contains('└───────────────────');
}

bool _isVerboseProductLog(String message) {
  final verbosePatterns = [
    '💡 Loading products for user',
    '💡 User is admin',
    '💡 Filter parameters',
    '💡 API result keys',
    '💡 Total products received',
    '💡 Parsed',
    '💡 Product:',
    '💡 Showing all',
    '💡 Product cache cleared',
    '💡 Scheduling token refresh',
    '💡 Analytics error',
    '🐛 Scheduling token refresh',
    '� Analytics error',
  ];

  return verbosePatterns.any((pattern) => message.contains(pattern));
}

bool _shouldFilterMessage(String message) {
  return message.contains('[GSI_LOGGER]') ||
      _isLoggerBoxOutput(message) ||
      _isVerboseProductLog(message);
}

/// Configure silent logging to reduce console noise
void _configureSilentLogging() {
  if (!kDebugMode) return;

  final originalDebugPrint = debugPrint;
  debugPrint = (String? message, {int? wrapWidth}) {
    // Avoid forwarding null messages to the debug service (causes "Cannot send Null" on web)
    if (message == null) return;

    // Drop overly verbose messages
    if (_shouldFilterMessage(message)) return;

    originalDebugPrint(message, wrapWidth: wrapWidth);
  };

  log('🔇 Verbose logging filtered - only important messages will show');
}

SemanticsHandle? _webSemanticsHandle;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    // Use clean website URLs (e.g. /cart) instead of Flutter's #/ route URLs.
    usePathUrlStrategy();
    // Keep browser URLs in sync with website page pushes as well as go() calls.
    GoRouter.optionURLReflectsImperativeAPIs = true;
  }

  // Web: expose the accessibility tree (semantics) so screen readers and
  // assistive tech can read the app; Flutter web keeps it off by default.
  if (kIsWeb) {
    // The handle must outlive main(): dropping it turns the tree back off.
    _webSemanticsHandle = SemanticsBinding.instance.ensureSemantics();
  }

  // Make status bar transparent with dark icons for light background
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark, // Dark icons (Android)
      statusBarBrightness: Brightness.light, // Dark text/icons (iOS)
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(const ProviderScope(child: StartupApp()));
}

class StartupApp extends StatefulWidget {
  const StartupApp({super.key});

  @override
  State<StartupApp> createState() => _StartupAppState();
}

class _StartupAppState extends State<StartupApp> {
  ProviderContainer? _providerContainer;
  Object? _startupError;
  StackTrace? _startupStackTrace;
  bool _isBootstrapping = true;

  @override
  void initState() {
    super.initState();
    _bootstrapApp();
  }

  @override
  void dispose() {
    _providerContainer?.dispose();
    super.dispose();
  }

  Future<void> _bootstrapApp() async {
    try {
      await _initializeApp().timeout(const Duration(seconds: 25));

      final providerContainer = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(_globalSharedPreferences),
        ],
      );

      await _preloadAuthState(providerContainer);

      if (!mounted) {
        providerContainer.dispose();
        return;
      }

      setState(() {
        _providerContainer = providerContainer;
        _isBootstrapping = false;
      });
      unawaited(_warmUpBackgroundServices());
    } catch (e, stack) {
      log('Critical initialization error: $e');
      log('$stack');
      if (!mounted) return;
      setState(() {
        _startupError = e;
        _startupStackTrace = stack;
        _isBootstrapping = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_startupError != null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        title: AppConstants.appName,
        home: Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Center(
                        child: Icon(Icons.error, size: 48, color: Colors.red),
                      ),
                      const SizedBox(height: 16),
                      const Center(
                        child: Text(
                          'App initialization failed',
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Error: $_startupError',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      if (kDebugMode && _startupStackTrace != null) ...[
                        const SizedBox(height: 12),
                        SelectableText(
                          _startupStackTrace.toString(),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (_isBootstrapping || _providerContainer == null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppDesignSystem.lightTheme,
        home: kIsWeb ? const _WebBootScreen() : const ManualSplashScreen(),
      );
    }

    return UncontrolledProviderScope(
      container: _providerContainer!,
      child: const MyApp(),
    );
  }
}

class _WebBootScreen extends StatelessWidget {
  const _WebBootScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F6),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'MUDAY',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 4,
                    color: const Color(0xFF0F7B4D),
                  ),
            ),
            const SizedBox(height: 20),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.4),
            ),
          ],
        ),
      ),
    );
  }
}

class ManualSplashScreen extends StatelessWidget {
  const ManualSplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: ColoredBox(
        color: Colors.black,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Center(
              child: Image.asset(
                'assets/images/splash.jpg',
                width: constraints.maxWidth,
                fit: BoxFit.fitWidth,
                alignment: Alignment.center,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Initialize all app services and configurations
Future<void> _initializeApp() async {
  _configureSilentLogging();

  // Load environment variables first
  if (!kIsWeb) {
    try {
      await dotenv.load(fileName: ".env");
      log('Environment variables loaded successfully');
    } catch (e) {
      log('Failed to load .env file: $e');
    }
  }

  // Supabase is required by the auth and data providers before MyApp renders.
  try {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.anonKey,
      authOptions: kIsWeb
          ? const FlutterAuthClientOptions()
          : FlutterAuthClientOptions(
              localStorage: SecureSupabaseLocalStorage(
                persistSessionKey:
                    'sb-${Uri.parse(SupabaseConfig.url).host.split('.').first}-auth-token',
              ),
            ),
    ).timeout(const Duration(seconds: 10));
    log('Supabase initialized successfully');
  } catch (e) {
    throw StateError(
      'Supabase initialization failed for ${SupabaseConfig.url}: $e',
    );
  }

  // Initialize SharedPreferences first (needed by other services)
  await _initializeSharedPreferences().timeout(const Duration(seconds: 5));

  await _migrateLegacyProductCaches();

  await _initializePathProvider();
  final hasSeenOnboarding =
      _globalSharedPreferences.getBool('seenOnboarding') ?? false;
  appInitialLocation = hasSeenOnboarding ? '/' : '/onboarding';
}

/// Services the first frame does not need. They warm up after the app is on
/// screen so a slow push or analytics SDK never holds the splash.
Future<void> _warmUpBackgroundServices() async {
  await CrashReportingService.initialize();
  await _initializeNotifications();
  if (!kIsWeb) {
    try {
      await BackgroundSyncService.instance.initialize();
    } catch (e) {
      log('OS background sync registration failed; foreground recovery remains active: $e');
    }
  }
  await _initializeOfflineFirst();
  await _initializeAnalytics();
  await _initializeAuth();
  // A website opens directly into the storefront/login flow. Onboarding is
  // retained only for native app installations.
  if (kIsWeb) appInitialLocation = '/';
  await _initializeDataPreloading();
}

Future<void> _initializeOfflineFirst() async {
  try {
    // Note: This was using legacy ApiConfig.baseUrl.
    // Refactoring to use Supabase URL or local DB directly.
    final syncDio = Dio(
      BaseOptions(
        baseUrl: SupabaseConfig.url,
        connectTimeout: const Duration(seconds: ApiConfig.timeoutSeconds),
        receiveTimeout: const Duration(seconds: ApiConfig.timeoutSeconds),
        sendTimeout: const Duration(seconds: ApiConfig.timeoutSeconds),
        contentType: 'application/json',
      ),
    );

    await OfflineFirstInitializer.initialize(
      httpClient: syncDio,
      syncConfig: const SyncSchedulerConfig(
        syncInterval: Duration(minutes: 5),
        syncOnConnect: true,
        periodicSync: true,
      ),
    );

    log('Offline-first services initialized successfully');
  } catch (e) {
    // Do not block startup if offline services fail; app should still boot.
    log('Offline-first initialization failed, continuing startup: $e');
  }
}

/// Initialize SharedPreferences globally for use by providers
Future<void> _initializeSharedPreferences() async {
  try {
    _globalSharedPreferences = await SharedPreferences.getInstance();
    log('SharedPreferences initialized successfully');
  } catch (e) {
    log('SharedPreferences initialization failed: $e');
    rethrow;
  }
}

Future<void> _migrateLegacyProductCaches() async {
  final currentVersion = _globalSharedPreferences.getString(
    _productCacheSchemaVersionKey,
  );
  if (currentVersion == _productCacheSchemaVersion) {
    return;
  }

  try {
    await Future.wait([
      DatabaseService.instance.clearAllData(),
      AppDatabase.instance.clearAllUserData(),
      ImageCacheManager.instance.clearCache(),
      DataPreloader.clearPreloadedData(),
      CacheService.clearWithPrefix('preloaded_'),
    ]);
    await _globalSharedPreferences.setString(
      _productCacheSchemaVersionKey,
      _productCacheSchemaVersion,
    );
    log('Legacy product caches cleared and schema version updated');
  } catch (e) {
    log('Legacy product cache migration failed: $e');
  }
}

/// Initialize path provider for persistent storage
Future<void> _initializePathProvider() async {
  if (kIsWeb) return;

  try {
    await path_provider.getApplicationDocumentsDirectory();
    log('Path provider initialized successfully');
  } catch (e) {
    log('Path provider failed, using default storage: $e');
  }
}

/// Initialize notification services
Future<void> _initializeNotifications() async {
  try {
    // Initialize FCM in the background; absent Firebase app config never blocks startup.
    await FcmPushService.instance.initialize().timeout(
      const Duration(seconds: 8),
    );
    // Bounded so a slow or blocked notification SDK never holds the splash screen.
    await ProductNotificationHelper.init().timeout(
      const Duration(seconds: 6),
    );
    log('Product notifications initialized successfully');
  } catch (e) {
    log('Notifications failed - continuing without push notifications: $e');
  }
}

/// Initialize first-party analytics without requesting cross-app tracking permission.
Future<void> _initializeAnalytics() async {
  try {
    // Bounded: analytics initialization must not keep the splash screen up.
    await AnalyticsService.getInstance().timeout(
      const Duration(seconds: 6),
    );
    log('AnalyticsService initialized successfully');
  } catch (e) {
    log(
      'AnalyticsService initialization failed - continuing without analytics: $e',
    );
  }
}

Future<void> _initializeAuth() async {
  try {
    // Auth preload will be executed after ProviderContainer is created
  } catch (e) {
    log('Auth preload failed - will initialize on demand: $e');
  }
}

/// Initialize background data preloading
Future<void> _initializeDataPreloading() async {
  try {
    // Start background preloading - don't await to avoid blocking app launch
    DataPreloader.startBackgroundPreloading();
    log('Background data preloading initiated');
  } catch (e) {
    log(
      'Data preloading initialization failed - continuing without preloading: $e',
    );
  }
}

/// Launch the main application
void _launchApp() {
  // Create a ProviderContainer with the SharedPreferences override so all
  // providers (including auth) run in the same container used by the app.
  final providerContainer = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(_globalSharedPreferences),
    ],
  );

  // Preload auth state inside the same container (timeout to avoid blocking)
  _preloadAuthState(providerContainer).ignore();

  runApp(
    UncontrolledProviderScope(container: providerContainer, child: MyApp()),
  );
}

/// Launch minimal app as fallback
void _launchMinimalApp() {
  try {
    WidgetsFlutterBinding.ensureInitialized();
  } catch (_) {}
  runApp(ProviderScope(child: MyApp()));
}

// Function to preload authentication state with timeout
Future<void> _preloadAuthState(ProviderContainer container) async {
  log('Preloading authentication state...');

  try {
    // Small delay before triggering providers, with timeout to avoid hangs
    await Future.delayed(
      const Duration(milliseconds: 100),
    ).timeout(const Duration(seconds: 5)).then((_) async {
      // Read the auth provider in the same container to trigger session restore
      container.read(authServiceProvider.notifier);
      log('Authentication state initialization triggered');
    });
  } catch (e) {
    log('Authentication preload timeout or error: $e');
    // Auth will initialize on first use if preload failed
  }
}

// App initial route - can be changed during initialization (onboarding)
String appInitialLocation = '/';

/// Routes that don't require authentication
const Set<String> publicRoutes = {
  '/onboarding',
  '/login',
  '/register',
  '/forgot-password',
  '/email-confirmation',
  '/seller-registration',
};

/// Routes that can be accessed with pending registration fee (logged in but fee not paid)
const Set<String> routesForPendingFee = {'/registration-fee'};

/// Check if a route is protected (requires full authentication)
bool _isProtectedRoute(String path) {
  // Check if the path is in the public routes list
  if (publicRoutes.contains(path)) {
    return false;
  }

  // Routes with path parameters - check the base path
  final basePath = path.split('/').take(2).join('/');
  if (publicRoutes.contains(basePath)) {
    return false;
  }

  return true;
}

// Create a router provider to make the router accessible throughout the app
final authRouterRefreshProvider = Provider<ValueNotifier<int>>((ref) {
  final notifier = ValueNotifier<int>(0);
  ref.listen<AuthState>(authServiceProvider, (_, __) {
    notifier.value++;
  });
  ref.onDispose(notifier.dispose);
  return notifier;
});

final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = ref.watch(authRouterRefreshProvider);

  return GoRouter(
    initialLocation: appInitialLocation,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authServiceProvider);
      final path = state.uri.path;
      if (path == '/account-deletion/confirm') return null;
      final hasSeenOnboarding =
          _globalSharedPreferences.getBool('seenOnboarding') ?? false;
      final isPublicRoute = !_isProtectedRoute(path);
      final isPendingFeeRoute = routesForPendingFee.contains(path);

      // A verified recovery link must reach the password form before the
      // ordinary protected-route redirect sends the user back to login.
      if (authState.isPasswordRecovery) {
        return path == '/reset-password' ? null : '/reset-password';
      }

      // Keep the web surface neutral while Supabase restores the session.
      // Once auth settles, the loading route resolves to the storefront or login.
      if (path == '/loading') {
        if (authState.isLoading) return null;
        return authState.isAuthenticated
            ? '/'
            : (!kIsWeb && !hasSeenOnboarding ? '/onboarding' : '/login');
      }

      // Signup confirmation must remain visible while AuthState settles back
      // to unauthenticated after Supabase creates the account.
      if (path == '/email-confirmation') {
        return null;
      }

      // Never render the protected shell while session restoration is pending.
      // This prevents stale local widgets from flashing before auth is resolved.
      if (authState.isLoading) {
        return '/loading';
      }

      // On the website, onboarding is intentionally skipped: visitors go
      // straight to the storefront or sign-in screen.
      if (kIsWeb && path == '/onboarding') {
        return authState.isAuthenticated ? '/' : '/login';
      }

      // If we are at root and not authenticated, decide where to go
      if (path == '/') {
        if (authState.pendingRegistrationFee) {
          return null; // Allow browsing root (TabsScreen)
        }
        if (!authState.isAuthenticated) {
          return kIsWeb || hasSeenOnboarding ? '/login' : '/onboarding';
        }
        return null; // Stay at root (TabsScreen)
      }

      // Order history, details, and tracking contain paid-member purchase data.
      // Keep this restriction at the router boundary so deep links cannot bypass
      // the Profile screen's membership gate.
      if (authState.hasLimitedAccess &&
          (path == '/orders' ||
              path.startsWith('/orders/') ||
              path == '/chats' ||
              path.endsWith('/chat'))) {
        return '/profile';
      }

      if (authState.pendingRegistrationFee) {
        if (path == '/search' || path.startsWith('/product')) {
          return null; // Allow browsing products
        }
        return isPendingFeeRoute ? null : '/registration-fee';
      }

      if (isPendingFeeRoute) {
        return authState.isAuthenticated ? '/' : '/login';
      }

      if (!kIsWeb && !authState.isAuthenticated && !hasSeenOnboarding) {
        return path == '/onboarding' ? null : '/onboarding';
      }

      if (!authState.isAuthenticated &&
          hasSeenOnboarding &&
          path == '/onboarding') {
        return '/login';
      }

      if (authState.isAuthenticated && isPublicRoute) {
        if (path == '/seller-registration' && authState.user?.isAdmin == true) {
          return null;
        }
        return '/';
      }

      // Public routes - always accessible
      if (isPublicRoute) {
        return null;
      }

      // Protected routes - require full authentication and paid fee
      if (!authState.isAuthenticated) {
        return '/login';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/loading',
        name: 'loading',
        builder: (context, state) =>
            kIsWeb ? const _WebBootScreen() : const ManualSplashScreen(),
      ),
      GoRoute(
        path: '/',
        name: 'home',
        builder: (context, state) => TabsScreen(),
      ),
      // Website-friendly URLs for the primary storefront sections. These
      // routes render the shared shell while keeping browser history, refresh,
      // and direct links aligned with the selected section.
      GoRoute(path: '/shop', name: 'shop', builder: (context, state) => const TabsScreen()),
      GoRoute(path: '/cart', name: 'cart', builder: (context, state) => const TabsScreen()),
      GoRoute(path: '/wishlist', name: 'wishlist', builder: (context, state) => const TabsScreen()),
      GoRoute(path: '/profile', name: 'profile', builder: (context, state) => const TabsScreen()),
      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) {
          final email = state.extra as String?;
          return LoginScreen(initialEmail: email);
        },
      ),
      GoRoute(
        path: '/forgot-password',
        name: 'forgotPassword',
        builder: (context, state) => const ForgotPasswordScreen(),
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
        path: '/email-confirmation',
        name: 'emailConfirmation',
        builder: (context, state) {
          final email = state.extra as String? ?? '';
          final isSeller = state.uri.queryParameters['seller'] == 'true';
          final isInvitation = state.uri.queryParameters['invited'] == 'true';
          return EmailConfirmationScreen(
            email: email,
            isSeller: isSeller,
            isInvitation: isInvitation,
          );
        },
      ),
      GoRoute(
        path: '/registration-fee',
        name: 'registrationFee',
        builder: (context, state) {
          final feeAmount = state.extra as double? ?? 9.99;
          final fromRegister =
              state.uri.queryParameters['fromRegister'] == 'true';
          return RegistrationFeeScreen(
            feeAmount: feeAmount,
            showRegistrationSuccess: fromRegister,
          );
        },
      ),
      GoRoute(
        path: '/seller-registration',
        name: 'sellerRegistration',
        builder: (context, state) {
          final email = state.extra as String?;
          final isAdminCreated =
              state.uri.queryParameters['adminCreated'] == 'true';
          return SellerRegistrationScreen(
            initialEmail: email,
            isAdminCreated: isAdminCreated,
          );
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
        path: '/admin/seller-approvals',
        name: 'adminSellerApprovals',
        builder: (context, state) => const AdminSellerApprovalsScreen(),
      ),
      GoRoute(
        path: '/admin/user-management',
        name: 'adminUserManagement',
        builder: (context, state) => AdminUserManagement(),
      ),
      GoRoute(
        path: '/admin/product-management',
        name: 'adminProductManagement',
        builder: (context, state) => const ManageProductsScreen(),
      ),
      GoRoute(
        path: '/products/:type',
        name: 'products',
        builder: (context, state) {
          final type = state.pathParameters['type'] ?? 'all';
          String categoryTitle = 'All Products';
          String? subcategory;

          switch (type) {
            case 'new-arrivals':
              categoryTitle = 'New Arrivals';
              break;
            case 'flash-sales':
              categoryTitle = 'Flash Sales';
              break;
            case 'recommended':
              categoryTitle = 'Recommended';
              break;
            case 'trending':
              categoryTitle = 'Trending';
              break;
            default:
              categoryTitle = type
                  .split('-')
                  .map(
                    (word) =>
                        word.isNotEmpty
                            ? '${word[0].toUpperCase()}${word.substring(1)}'
                            : '',
                  )
                  .join(' ');
              break;
          }

          return ProductGridScreen(
            brand: '',
            category: categoryTitle,
            subcategory: subcategory,
          );
        },
      ), // Product Detail Route
      GoRoute(
        path: '/product/:id',
        name: 'productDetail',
        builder: (context, state) {
          final productId = state.pathParameters['id']!;
          return ProductDetailScreen(productId: productId);
        },
      ),
      GoRoute(
        path: '/p/:id',
        name: 'productDetailShort',
        builder: (context, state) {
          final productId = state.pathParameters['id']!;
          return ProductDetailScreen(productId: productId);
        },
      ),
      GoRoute(
        path: '/product/:id/chat',
        name: 'productChat',
        builder: (context, state) {
          final productId = state.pathParameters['id']!;
          final extra =
              (state.extra is Map)
                  ? Map<String, dynamic>.from(state.extra as Map)
                  : const <String, dynamic>{};
          return ProductChatScreen(
            productId: productId,
            sellerId: '${extra['sellerId'] ?? ''}',
            buyerId: extra['buyerId']?.toString(),
            productName: '${extra['productName'] ?? 'this product'}',
            sellerName: extra['sellerName']?.toString(),
            initialProduct: extra['initialProduct'] as ProductSnapshot?,
          );
        },
      ),
      GoRoute(
        path: '/seller/:id/chat',
        name: 'sellerChat',
        builder: (context, state) {
          final sellerId = state.pathParameters['id']!;
          final extra =
              (state.extra is Map)
                  ? Map<String, dynamic>.from(state.extra as Map)
                  : const <String, dynamic>{};
          return ProductChatScreen(
            productId: null,
            sellerId: sellerId,
            buyerId: extra['buyerId']?.toString(),
            productName: 'this seller',
            sellerName: extra['sellerName']?.toString(),
          );
        },
      ),
      GoRoute(
        path: '/chats',
        name: 'chatInbox',
        builder: (context, state) => const ChatInboxScreen(),
      ),
      // All Sellers Route
      GoRoute(
        path: '/sellers',
        name: 'allSellers',
        builder: (context, state) => const AllSellersScreen(),
      ),
      // Seller Profile Route
      GoRoute(
        path: '/seller/:id',
        name: 'sellerProfile',
        builder: (context, state) {
          final sellerId = state.pathParameters['id']!;
          return SellerProfileScreen(sellerId: sellerId);
        },
      ),
      // Seller Dashboard Route
      GoRoute(
        path: '/seller/dashboard',
        name: 'sellerDashboard',
        builder: (context, state) => const SellerDashboardScreen(),
      ),
      // Seller Orders & Fulfillment Route
      GoRoute(
        path: '/seller/orders',
        name: 'sellerOrders',
        builder: (context, state) => const SellerOrdersScreen(),
      ),
      GoRoute(
        path: '/seller/analytics',
        name: 'sellerAnalytics',
        builder: (context, state) => const SellerAnalyticsScreen(),
      ),
      // Product Management Routes
      GoRoute(
        path: '/manage/products',
        name: 'manageProducts',
        builder: (context, state) => const ManageProductsScreen(),
      ),
      GoRoute(
        path: '/add-product',
        name: 'addProduct',
        builder: (context, state) => const AddProductScreen(),
      ),
      GoRoute(
        path: '/edit-product/:id',
        name: 'editProduct',
        builder: (context, state) {
          final productId = state.pathParameters['id']!;
          return AddProductScreen(productId: productId);
        },
      ),
      // Profile Related Routes
      GoRoute(
        path: '/settings',
        name: 'settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/blocked-accounts',
        name: 'blocked-accounts',
        builder: (context, state) => const BlockedAccountsScreen(),
      ),
      GoRoute(
        path: '/size-guide',
        name: 'sizeGuide',
        builder: (context, state) => const SizeGuideScreen(),
      ),
      GoRoute(
        path: '/my-info',
        name: 'myInfo',
        builder: (context, state) => const MyInfoScreen(),
      ),
      GoRoute(
        path: '/reset-password',
        name: 'resetPassword',
        builder: (context, state) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: '/account-deletion/confirm',
        name: 'accountDeletionConfirm',
        builder: (context, state) => AccountDeletionConfirmationScreen(
          token: state.uri.queryParameters['token'] ?? '',
        ),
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
      GoRoute(
        path: '/admin-tools',
        name: 'adminTools',
        builder: (context, state) => const AdminToolsScreen(),
      ),
      // Saved Addresses Route
      GoRoute(
        path: '/addresses',
        name: 'addresses',
        builder: (context, state) => const SavedAddressesScreen(),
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
      // Orders History Route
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
          return OrderDetailsScreen(orderId: orderId);
        },
      ),
      GoRoute(
        path: '/orders/:id/tracking',
        name: 'orderTracking',
        builder: (context, state) {
          final orderId = state.pathParameters['id']!;
          return OrderTrackingScreen(orderId: orderId);
        },
      ),
      // Payment Methods Route
      GoRoute(
        path: '/payment-methods',
        name: 'paymentMethods',
        builder: (context, state) => const PaymentMethodsScreen(),
      ),
      // Saved Addresses Route Alias
      GoRoute(
        path: '/saved-addresses',
        name: 'savedAddresses',
        builder: (context, state) => const SavedAddressesScreen(),
      ),
      // Help Center Route
      GoRoute(
        path: '/help-center',
        name: 'helpCenter',
        builder: (context, state) => const HelpCenterScreen(),
      ),
      GoRoute(
        path: '/help',
        name: 'help',
        builder: (context, state) => const HelpCenterScreen(),
      ),
      // Legal document routes (deep links)
      GoRoute(
        path: '/legal/privacy',
        name: 'privacyPolicy',
        builder:
            (context, state) => const LegalDocumentScreen(
              assetPath: 'assets/legal/privacy_policy.md',
              title: 'Privacy Policy',
            ),
      ),
      GoRoute(
        path: '/legal/privacy-policy',
        name: 'privacyPolicyFull',
        builder:
            (context, state) => const LegalDocumentScreen(
              assetPath: 'assets/legal/privacy_policy.md',
              title: 'Privacy Policy',
            ),
      ),
      GoRoute(
        path: '/legal/about',
        name: 'about',
        builder:
            (context, state) => const LegalDocumentScreen(
              assetPath: 'assets/legal/about.md',
              title: 'About',
            ),
      ),
      GoRoute(
        path: '/legal/terms',
        name: 'termsOfService',
        builder:
            (context, state) => const LegalDocumentScreen(
              assetPath: 'assets/legal/terms_of_service.md',
              title: 'Terms of Service',
            ),
      ),
      GoRoute(
        path: '/legal/terms-of-service',
        name: 'termsOfServiceFull',
        builder:
            (context, state) => const LegalDocumentScreen(
              assetPath: 'assets/legal/terms_of_service.md',
              title: 'Terms of Service',
            ),
      ),
    ],
  );
});

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Provider state must not be changed synchronously from initState: the
    // root widget is still participating in the initial widget-tree build.
    // Seed the platform value once the first frame has completed instead.
    _scheduleSystemBrightnessSync();
  }

  @override
  void didChangePlatformBrightness() {
    // Platform brightness notifications can arrive during a frame. Defer the
    // provider write until the current widget-tree build has fully completed.
    _scheduleSystemBrightnessSync();
  }

  void _scheduleSystemBrightnessSync() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final brightness =
          WidgetsBinding.instance.platformDispatcher.platformBrightness;
      final controller = ref.read(systemBrightnessProvider.notifier);
      if (controller.state != brightness) {
        controller.state = brightness;
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Future<void> didChangeAppLifecycleState(AppLifecycleState state) async {
    if (state == AppLifecycleState.resumed) {
      // Refresh the remote capture policy when returning to the foreground.
      ref.read(screenshotProtectionProvider.notifier).refresh();
      log('App resumed, checking auth state');
    }
  }

  @override
  Widget build(BuildContext context) {
    try {
      final themeMode = ref.watch(themeModeProvider);
      final appLocale = ref.watch(appLocaleProvider);
      final isDarkMode = ref.watch(isDarkModeProvider);
      ref.watch(screenshotProtectionProvider);
      final router = ref.watch(routerProvider);
      // Keep the token mirror in sync so AppDesignSystem getters resolve
      // to the dark palette wherever a BuildContext is not available.
      AppDesignSystem.darkMode = isDarkMode;

      return MaterialApp.router(
        title: AppConstants.appName,
        theme: AppDesignSystem.lightTheme,
        darkTheme: AppDesignSystem.darkTheme,
        themeMode: themeMode,
        locale: appLocale,
        routerConfig: router,
        localizationsDelegates: AppLocalization.localizationsDelegates,
        supportedLocales: AppLocalization.supportedLocales,
        // Add error handling for the entire app
        builder: (context, child) {
          // Handle any uncaught errors in the widget tree
          ErrorWidget.builder = (FlutterErrorDetails errorDetails) {
            // Keep the friendly error screen, but preserve the real failure
            // details so device-only rendering errors can be diagnosed.
            FlutterError.dumpErrorToConsole(errorDetails);
            final exception = errorDetails.exceptionAsString();
            final stackTrace = errorDetails.stack?.toString() ?? 'No stack trace available.';
            final diagnostic = [
              'MUDAY WIDGET ERROR',
              'Exception: $exception',
              'Library: ${errorDetails.library ?? 'unknown'}',
              'Context: ${errorDetails.context?.toDescription() ?? 'unknown'}',
              'Stack trace:',
              stackTrace,
            ].join('\n');

            return Material(
              color: Colors.red,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error, color: Colors.white, size: 48),
                      const SizedBox(height: 12),
                      const Text(
                        'App Error',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'The app encountered an error. Copy the diagnostic details and send them to support.',
                        style: TextStyle(color: Colors.white),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: SingleChildScrollView(
                            child: SelectableText(
                              diagnostic,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: diagnostic));
                          },
                          icon: const Icon(Icons.copy),
                          label: const Text('Copy diagnostic details'),
                          style: ElevatedButton.styleFrom(
                            foregroundColor: Colors.red,
                            backgroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          };

          final routedChild = child ?? const SizedBox.shrink();
          final theme = Theme.of(context);
          final isDark = theme.brightness == Brightness.dark;
          // In light mode, use the same full-bleed Ethiopian lifestyle
          // photograph as the original app. Keep it behind every routed screen
          // so the treatment is consistent across the entire native app.
          final useEthiopianBackdrop = !kIsWeb;
          final overlayStyle = SystemUiOverlayStyle(
            statusBarColor: useEthiopianBackdrop
                ? Colors.transparent
                : theme.scaffoldBackgroundColor,
            statusBarIconBrightness:
                isDark ? Brightness.light : Brightness.dark,
            statusBarBrightness:
                isDark ? Brightness.dark : Brightness.light,
            systemNavigationBarColor: useEthiopianBackdrop
                ? Colors.transparent
                : theme.scaffoldBackgroundColor,
            systemNavigationBarIconBrightness:
                isDark ? Brightness.light : Brightness.dark,
          );

          final nativeApp = Theme(
            // Let the root image show through Scaffold surfaces while keeping
            // Material cards, dialogs, and controls on their own theme colors.
            data: theme.copyWith(
              scaffoldBackgroundColor: useEthiopianBackdrop
                  ? Colors.transparent
                  : theme.scaffoldBackgroundColor,
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (useEthiopianBackdrop) ...[
                  // One persistent, cached textile layer sits behind the
                  // router. Individual screens must not instantiate copies.
                  Positioned.fill(child: AppBackground(isDark: isDark)),
                ],
                routedChild,
              ],
            ),
          );

          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: overlayStyle,
            child: kIsWeb
                ? WebsiteFrame(router: router, child: routedChild)
                : nativeApp,
          );
        },
      );
    } catch (e) {
      log('Critical error in MyApp build: $e');

      // Return a minimal fallback app
      return MaterialApp(
        title: AppConstants.appName,
        home: Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error, size: 48, color: Colors.red),
                SizedBox(height: 16),
                Text('App initialization failed'),
                SizedBox(height: 8),
                Text('Please restart the app'),
              ],
            ),
          ),
        ),
      );
    }
  }
}
