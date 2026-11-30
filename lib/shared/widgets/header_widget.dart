import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:badges/badges.dart' as badges;
import 'package:zemen/app/theme/theme_provider.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/profile/presentation/screens/profile_screen.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/features/notifications/presentation/providers/notification_provider.dart';
import 'package:zemen/features/chat/presentation/providers/chat_provider.dart';
import 'package:zemen/features/shell/presentation/screens/tabs_screen.dart'; // Added import for TabsScreen navigation
import 'package:zemen/shared/widgets/app_logo.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/utils/responsive_layout.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';

class HeaderWidget extends ConsumerWidget {
  final Function(bool) onSearchFocus;
  final ValueChanged<String>? onCategorySelected;
  final TextEditingController searchController;

  HeaderWidget({
    required this.onSearchFocus,
    this.onCategorySelected,
    TextEditingController? searchController,
    super.key,
  }) : searchController = searchController ?? TextEditingController();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDarkMode = ref.watch(themeModeProvider) == ThemeMode.dark;
    final isSmallScreen =
        ResponsiveLayout.getDeviceType(context) == DeviceType.mobile;

    return Material(
      color: Colors.transparent,
      elevation: 0,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            decoration: BoxDecoration(
              color: theme.scaffoldBackgroundColor,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(13), // 0.05 * 255 ~= 13
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: SafeArea(
              bottom: false,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: EdgeInsets.symmetric(
                  horizontal: isSmallScreen ? 16 : 24,
                  vertical: 12,
                ),
                child:
                    isSmallScreen
                        ? _buildMobileHeader(theme, isDarkMode, context)
                        : _buildDesktopHeader(theme, isDarkMode, context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileHeader(
    ThemeData theme,
    bool isDarkMode,
    BuildContext context,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Brand and logo section
        _buildBrandLogo(theme),

        // Action buttons
        Row(
          children: [
            _buildActionButton(
              icon: Icons.search,
              theme: theme,
              onPressed: () => context.push('/search'),
            ),
            const SizedBox(width: 4),
            Consumer(
              builder: (context, ref, _) {
                final unreadCount = ref.watch(chatProvider).unreadCount;
                return _buildActionButton(
                  icon: Icons.forum_outlined,
                  badgeCount: unreadCount,
                  theme: theme,
                  onPressed: () => context.push('/chats'),
                  label: 'Messages',
                );
              },
            ),
            const SizedBox(width: 4),
            Consumer(
              builder: (context, ref, _) {
                final wishlistState = ref.watch(wishlistProvider);
                final totalWishlistItems = wishlistState.items.length;

                return _buildActionButton(
                  icon: Icons.favorite_border_outlined,
                  badgeCount: totalWishlistItems,
                  theme: theme,
                  onPressed: () {
                    // Navigate to wishlist tab (index 3)
                    TabsScreen.navigateToTab(context, 3);
                  },
                );
              },
            ),
            const SizedBox(width: 4),
            Consumer(
              builder: (context, ref, _) {
                final notificationState = ref.watch(notificationProvider);
                final unreadCount = notificationState.unreadCount;

                return _buildActionButton(
                  icon: Icons.notifications_outlined,
                  badgeCount: unreadCount,
                  theme: theme,
                  onPressed: () => context.push('/notifications'),
                );
              },
            ),
            const SizedBox(width: 4),
            Consumer(
              builder: (context, ref, _) {
                final cartState = ref.watch(cartProviderNotifier);
                final totalCartItems = cartState.items.length;

                return _buildActionButton(
                  icon: Icons.shopping_cart_outlined,
                  badgeCount: totalCartItems,
                  theme: theme,
                  onPressed: () {
                    // Navigate to cart tab (index 2)
                    TabsScreen.navigateToTab(context, 2);
                  },
                );
              },
            ),
            const SizedBox(width: 4),
            _buildUserAvatar(context, theme),
          ],
        ),
      ],
    );
  }

  Widget _buildDesktopHeader(
    ThemeData theme,
    bool isDarkMode,
    BuildContext context,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Brand logo
        _buildBrandLogo(theme),

        // Search field - expanded in the middle
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: _buildSearchField(theme, isDarkMode, context: context),
          ),
        ),

        // Action buttons
        Row(
          children: [
            // Wishlist
            Consumer(
              builder: (context, ref, _) {
                final wishlistState = ref.watch(wishlistProvider);
                final totalWishlistItems = wishlistState.items.length;

                return _buildActionButton(
                  icon: Icons.favorite_border_outlined,
                  theme: theme,
                  badgeCount: totalWishlistItems,
                  onPressed: () {
                    // Navigate to wishlist tab (index 3)
                    TabsScreen.navigateToTab(context, 3);
                  },
                  showLabel: false,
                  label: 'Wishlist',
                );
              },
            ),
            const SizedBox(width: 8),

            // Notifications
            Consumer(
              builder: (context, ref, _) {
                final notificationState = ref.watch(notificationProvider);
                final unreadCount = notificationState.unreadCount;

                return _buildActionButton(
                  icon: Icons.notifications_outlined,
                  theme: theme,
                  badgeCount: unreadCount,
                  onPressed: () => context.push('/notifications'),
                  showLabel: false,
                  label: 'Notifications',
                );
              },
            ),
            const SizedBox(width: 8),

            // Messages
            Consumer(
              builder: (context, ref, _) {
                final unreadCount = ref.watch(chatProvider).unreadCount;

                return _buildActionButton(
                  icon: Icons.forum_outlined,
                  theme: theme,
                  badgeCount: unreadCount,
                  onPressed: () => context.push('/chats'),
                  showLabel: false,
                  label: 'Messages',
                );
              },
            ),
            const SizedBox(width: 8),

            // Cart
            Consumer(
              builder: (context, ref, _) {
                final cartState = ref.watch(cartProviderNotifier);
                final totalCartItems = cartState.items.length;

                return _buildActionButton(
                  icon: Icons.shopping_cart_outlined,
                  theme: theme,
                  badgeCount: totalCartItems,
                  onPressed: () {
                    // Navigate to cart tab (index 2)
                    TabsScreen.navigateToTab(context, 2);
                  },
                  showLabel: false,
                  label: 'Cart',
                );
              },
            ),
            const SizedBox(width: 8),

            // User profile
            _buildUserAvatar(context, theme),
          ],
        ),
      ],
    );
  }

  Widget _buildBrandLogo(ThemeData theme) {
    return GestureDetector(
      onTap: () {
        // Navigate to home tab (index 0) when logo is clicked
        Builder(
          builder: (context) {
            TabsScreen.navigateToTab(context, 0);
            return const SizedBox.shrink();
          },
        );
      },
      child: Row(
        children: [
          // Use the vector logo asset in the header
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: AppLogo(height: 32),
          ),
        ],
      ),
    );
  }

  Widget _buildUserAvatar(BuildContext context, ThemeData theme) {
    return Consumer(
      builder: (context, ref, _) {
        final authState = ref.watch(authServiceProvider);

        // Get first letter of user name for avatar, if available
        final String avatarText =
            authState.isAuthenticated && authState.user?.name != null
                ? authState.user!.name[0].toUpperCase()
                : '';
        final bool hasPhoto = (authState.user?.photoUrl ?? '').isNotEmpty;

        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              PageRouteBuilder(
                pageBuilder:
                    (context, animation, secondaryAnimation) =>
                        const ProfileScreen(),
                transitionsBuilder: (
                  context,
                  animation,
                  secondaryAnimation,
                  child,
                ) {
                  const begin = Offset(0.0, 1.0);
                  const end = Offset.zero;
                  const curve = Curves.easeOutQuint;

                  var tween = Tween(
                    begin: begin,
                    end: end,
                  ).chain(CurveTween(curve: curve));
                  var offsetAnimation = animation.drive(tween);

                  return SlideTransition(
                    position: offsetAnimation,
                    child: FadeTransition(opacity: animation, child: child),
                  );
                },
              ),
            );
          },
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              gradient:
                  authState.isAuthenticated && !hasPhoto
                      ? AppDesignSystem.ethiopianGradient
                      : null,
              color:
                  authState.isAuthenticated ? null : theme.colorScheme.surface,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.shadow.withAlpha(
                    26,
                  ), // 0.1 * 255 ~= 26
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
              image:
                  hasPhoto
                      ? DecorationImage(
                        image: NetworkImage(
                          normalizeImageUrlForDisplay(
                            authState.user!.photoUrl!,
                          ),
                        ),
                        fit: BoxFit.cover,
                      )
                      : null,
            ),
            width: 40,
            height: 40,
            child: Center(
              child:
                  authState.isAuthenticated && !hasPhoto
                      ? Text(
                        avatarText,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      )
                      : !authState.isAuthenticated
                      ? Icon(
                        Icons.person_outline,
                        size: 20,
                        color: theme.colorScheme.onSurface,
                      )
                      : null,
            ),
          ),
        );
      },
    );
  }

  Widget _buildSearchField(
    ThemeData theme,
    bool isDarkMode, {
    bool isMobile = false,
    required BuildContext context,
  }) {
    return GestureDetector(
      onTap: () => context.push('/search'),
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color:
              isDarkMode
                  ? theme.colorScheme.surface
                  : theme.colorScheme.surface.withAlpha(
                    230,
                  ), // 0.9 * 255 ~= 230
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(8), // 0.03 * 255 ~= 8
              blurRadius: 8,
              spreadRadius: 0,
              offset: const Offset(0, 2),
            ),
          ],
          border: Border.all(
            color: theme.colorScheme.outline.withAlpha(51), // 0.2 * 255 ~= 51
            width: 1.0,
          ),
        ),
        child: TextField(
          controller: searchController,
          decoration: InputDecoration(
            hintText: 'Search products, brands, categories...',
            hintStyle: TextStyle(
              color: theme.colorScheme.onSurface.withAlpha(
                128,
              ), // 0.5 * 255 ~= 128
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
            prefixIcon: Padding(
              padding: const EdgeInsets.only(left: 16.0, right: 8.0),
              child: Icon(
                Icons.search_rounded,
                color: theme.colorScheme.onSurface.withAlpha(
                  153,
                ), // 0.6 * 255 ~= 153
                size: 20,
              ),
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 48,
              minHeight: 48,
            ),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            suffixIcon:
                isMobile ? null : _buildSearchSuffixButton(theme, context),
          ),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: theme.colorScheme.onSurface,
          ),
          onTap: () {
            onSearchFocus(true);
            context.push('/search');
          },
          readOnly: true,
          enableInteractiveSelection: false,
        ),
      ),
    );
  }

  Widget _buildSearchSuffixButton(ThemeData theme, BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: IconButton(
        icon: const Icon(
          Icons.tune_rounded,
          size: 18,
          color: Colors.black,
        ), // Dark icon on gold background
        onPressed: () => context.push('/search'),
        tooltip: 'Advanced Search',
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required ThemeData theme,
    required VoidCallback onPressed,
    int badgeCount = 0,
    bool showLabel = false,
    String? label,
  }) {
    return badges.Badge(
      showBadge: badgeCount > 0,
      position: badges.BadgePosition.topEnd(top: -2, end: -2),
      badgeContent:
          badgeCount > 0
              ? Text(
                badgeCount > 99 ? '99+' : badgeCount.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              )
              : null,
      badgeStyle: badges.BadgeStyle(
        padding: const EdgeInsets.all(5),
        badgeColor: theme.colorScheme.error,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: Icon(icon, size: 20),
            color: theme.colorScheme.onSurface,
            splashRadius: 24,
            onPressed: onPressed,
            tooltip: label,
          ),
          if (showLabel && label != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
