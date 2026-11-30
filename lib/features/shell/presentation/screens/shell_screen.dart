import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/core/design/app_design_system.dart';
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
import 'package:zemen/features/chat/presentation/providers/chat_provider.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/shared/providers/offline_providers.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/modern_web_header.dart';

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
    // Fetch cart, wishlist, and notifications data when shell initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(cartProviderNotifier.notifier).fetchCart();
      ref.read(wishlistProvider.notifier).fetchWishlist();
      ref.read(notificationProvider.notifier).initialize();
      ref.read(chatProvider.notifier).initialize();

      final authState = ref.read(authServiceProvider);
      if (authState.isAuthenticated) {
        ref
            .read(notificationProvider.notifier)
            .syncPushTokenForAuthenticatedUser();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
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
    final isOffline = ref.watch(isOfflineProvider);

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

    final isDesktop = WebLayout.isDesktopWeb(context);

    return Scaffold(
      body: isDesktop
          ? Column(
              children: [
                ModernWebHeader(
                  selectedIndex: selectedIndex,
                  onTabSelected: (index) => navigateToTab(context, index),
                ),
                if (isOffline)
                  Container(
                    width: double.infinity,
                    color: AppDesignSystem.warning,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: const SafeArea(
                      bottom: false,
                      child: Row(
                        children: [
                          Icon(Icons.cloud_off, color: Colors.white, size: 16),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Offline mode: showing cached data',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                Expanded(
                  child: IndexedStack(
                    index: selectedIndex,
                    children: _screens,
                  ),
                ),
              ],
            )
          : Column(
              children: [
                if (isOffline)
                  Container(
                    width: double.infinity,
                    color: AppDesignSystem.warning,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: const SafeArea(
                      bottom: false,
                      child: Row(
                        children: [
                          Icon(Icons.cloud_off, color: Colors.white, size: 16),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Offline mode: showing cached data',
                              style: TextStyle(color: Colors.white, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                Expanded(
                  child: IndexedStack(index: selectedIndex, children: _screens),
                ),
              ],
            ),
      bottomNavigationBar: isDesktop ? null : const ShellNavigation(),
      floatingActionButton: isDesktop ? null : _buildFloatingActionButton(),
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
      return FloatingActionButton(
        onPressed: () {
          context.pushNamed('addProduct');
        },
        tooltip: 'Add Product',
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      );
    }

    if (user?.isBuyer == true) {
      return FloatingActionButton(
        onPressed: _shareAppLink,
        tooltip: 'Share app',
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        child: const Icon(Icons.share_rounded),
      );
    }

    return null;
  }
}
