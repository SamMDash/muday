import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/app/theme/theme_provider.dart';
import 'package:zemen/shared/utils/share_helper.dart';
import 'package:zemen/features/shell/presentation/navigation/shell_navigation.dart';
import 'package:zemen/features/shell/presentation/providers/navigation_provider.dart';
import 'package:zemen/features/home/presentation/screens/home_screen.dart';
import 'package:zemen/features/shop/presentation/screens/shop_screen.dart';
import 'package:zemen/features/wishlist/presentation/screens/wishlist_screen.dart';
import 'package:zemen/features/cart/presentation/screens/cart_screen.dart';
import 'package:zemen/features/profile/presentation/screens/profile_screen.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/features/notifications/presentation/providers/notification_provider.dart';
import 'package:zemen/features/notifications/data/services/fcm_push_service.dart';
import 'package:zemen/features/chat/presentation/providers/chat_provider.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/core/services/data_preloader.dart';

/// Main shell screen that contains the navigation and content screens
class ShellScreen extends ConsumerStatefulWidget {
  const ShellScreen({super.key});

  /// Static method to navigate to a specific tab
  static const _tabPaths = <String>['/', '/shop', '/cart', '/wishlist', '/profile'];

  static void navigateToTab(BuildContext context, int tabIndex) {
    final ref = ProviderScope.containerOf(context);
    ref.read(navigationStateProvider.notifier).setSelectedTab(tabIndex);
    if (kIsWeb && tabIndex >= 0 && tabIndex < _tabPaths.length) {
      context.go(_tabPaths[tabIndex]);
    }
  }

  @override
  ConsumerState<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends ConsumerState<ShellScreen> {
  bool _hasSignedIn = false; // Track if user has recently signed in

  void _handlePushNotificationOpened() {
    final notificationId = FcmPushService.instance.consumePendingNotificationId();
    if (notificationId == null || !mounted) return;
    context.go('/notifications');
  }
  final List<Widget> _screens = [
    const HomeScreen(),
    const ShopScreen(),
    const CartScreen(),
    const WishlistScreen(),
    const ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    FcmPushService.openedNotificationId.addListener(_handlePushNotificationOpened);
    // Fetch cart, wishlist, and notifications data when shell initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(cartProviderNotifier.notifier).fetchCart();
      ref.read(wishlistProvider.notifier).fetchWishlist();
      ref.read(notificationProvider.notifier).initialize();
      ref.read(chatProvider.notifier).initialize();
      _handlePushNotificationOpened();

      final authState = ref.read(authServiceProvider);
      if (authState.isAuthenticated) {
        ref
            .read(notificationProvider.notifier)
            .syncPushTokenForAuthenticatedUser();
      }
    });
  }

  @override
  void dispose() {
    FcmPushService.openedNotificationId.removeListener(_handlePushNotificationOpened);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Keep shell-level controls (including the contextual FAB) theme reactive.
    ref.watch(isDarkModeProvider);
    final navigationState = ref.watch(navigationStateProvider);
    final routePath = GoRouterState.of(context).uri.path;
    final routeTabIndex = switch (routePath) {
      '/shop' => 1,
      '/cart' => 2,
      '/wishlist' => 3,
      '/profile' => 4,
      _ => null,
    };
    final selectedIndex = routeTabIndex ?? navigationState.selectedTabIndex;

    // Listen for auth state changes and sync wishlist when user signs in
    ref.listen(authServiceProvider, (AuthState? previous, AuthState current) {
      if (previous != null &&
          !previous.isAuthenticated &&
          current.isAuthenticated &&
          !_hasSignedIn) {
        // User just signed in, sync local data to server and fetch notifications
        _hasSignedIn = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ref.read(wishlistProvider.notifier).syncLocalWishlistToServer();
          ref.read(cartProviderNotifier.notifier).syncLocalCartToServer();
          ref.read(notificationProvider.notifier).initialize();
          ref.read(chatProvider.notifier).initialize();
          DataPreloader.startBackgroundPreloading();
          ref
              .read(notificationProvider.notifier)
              .syncPushTokenForAuthenticatedUser();
        });
      } else if (previous != null &&
          previous.isAuthenticated &&
          !current.isAuthenticated) {
        // User signed out, reset the flag
        _hasSignedIn = false;
        ref.read(notificationProvider.notifier).unregisterCurrentDeviceToken();
        ref.read(chatProvider.notifier).reset();
      }
    });

    final authState = ref.watch(authServiceProvider);
    final isPreviewAccess =
        authState.pendingRegistrationFee || authState.hasLimitedAccess;
    final liftActionAbovePreviewBanner =
        selectedIndex == 0 && isPreviewAccess;

    return Scaffold(
      body: IndexedStack(index: selectedIndex, children: _screens),
      // The application-level WebsiteFrame supplies web navigation. The
      // native app retains its own bottom tabs and contextual floating action.
      bottomNavigationBar: kIsWeb ? null : const ShellNavigation(),
      floatingActionButton: kIsWeb
          ? null
          : Padding(
              // The Home screen owns a full-width membership prompt. Lift the
              // contextual action above it so neither control obscures the other.
              padding: EdgeInsets.only(
                bottom: liftActionAbovePreviewBanner ? 112 : 0,
              ),
              child: _buildFloatingActionButton(),
            ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Future<void> _shareAppLink() async {
    final shareUrls = <String>{SupabaseConfig.playStoreUrl};
    if (SupabaseConfig.appStoreUrl.isNotEmpty) {
      shareUrls.add(SupabaseConfig.appStoreUrl);
    }

    final shareText = shareUrls.length > 1
        ? 'Download MUDAY on the App Store and Google Play:\n${shareUrls.join('\n')}'
        : 'Download MUDAY: ${shareUrls.first}';

    await ShareHelper.shareText(
      context: context,
      text: shareText,
      subject: 'Download MUDAY',
      title: 'Download MUDAY',
    );
  }

  Widget? _buildFloatingActionButton() {
    final authState = ref.watch(authServiceProvider);
    final user = authState.user;

    if (user?.isSeller == true || user?.isAdmin == true) {
      return FloatingActionButton.extended(
        onPressed: () {
          context.pushNamed('addProduct');
        },
        tooltip: 'Add Product',
        backgroundColor: AppDesignSystem.primary,
        foregroundColor: AppDesignSystem.onPrimary,
        elevation: 3,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add product',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      );
    }

    if (user?.isBuyer == true) {
      return FloatingActionButton.extended(
        onPressed: _shareAppLink,
        tooltip: 'Share app',
        backgroundColor: AppDesignSystem.primary,
        foregroundColor: AppDesignSystem.onPrimary,
        elevation: 3,
        icon: const Icon(Icons.share_rounded),
        label: const Text(
          'Share app',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      );
    }

    return null;
  }
}
