import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/shell/presentation/providers/navigation_provider.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/core/design/app_design_system.dart';

/// Navigation component that handles the bottom tab bar
class ShellNavigation extends ConsumerWidget {
  const ShellNavigation({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final navigationState = ref.watch(navigationStateProvider);
    final routePath = GoRouterState.of(context).uri.path;
    final routeTabIndex = switch (routePath) {
      '/shop' => 1,
      '/cart' => 2,
      '/wishlist' => 3,
      '/profile' => 4,
      _ => null,
    };
    final selectedIndex = kIsWeb
        ? (routeTabIndex ?? navigationState.selectedTabIndex)
        : navigationState.selectedTabIndex;

    final cartItemsCount = ref.watch(cartProviderNotifier).items.length;
    final wishlistItemsCount = ref.watch(wishlistProvider).items.length;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      elevation: 8.0,
      color: isDark 
          ? AppDesignSystem.darkSurface.withValues(alpha: 0.9) 
          : Colors.white.withValues(alpha: 0.9),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(
            child: Image.asset('assets/images/ethiopattern.png', fit: BoxFit.cover),
          ),
          SafeArea(
            child: SizedBox(
              height: 60.0, // Increased by 25% (from 72.0)
              child: Row(
                children: [
                  _NavItem(
                    activeIcon: Icons.home,
                    inactiveIcon: Icons.home_outlined,
                    label: 'Home',
                    isSelected: selectedIndex == 0,
                    onTap: () => _selectTab(context, ref, 0),
                  ),
                  _NavItem(
                    activeIcon: Icons.storefront,
                    inactiveIcon: Icons.storefront_outlined,
                    label: 'Shop',
                    isSelected: selectedIndex == 1,
                    onTap: () => _selectTab(context, ref, 1),
                  ),
                  _NavItem(
                    activeIcon: Icons.shopping_bag,
                    inactiveIcon: Icons.shopping_bag_outlined,
                    label: 'Bag',
                    isSelected: selectedIndex == 2,
                    badgeCount: cartItemsCount,
                    onTap: () => _selectTab(context, ref, 2),
                  ),
                  _NavItem(
                    activeIcon: Icons.favorite,
                    inactiveIcon: Icons.favorite_border,
                    label: 'Wishlist',
                    isSelected: selectedIndex == 3,
                    badgeCount: wishlistItemsCount,
                    onTap: () => _selectTab(context, ref, 3),
                  ),
                  _NavItem(
                    activeIcon: Icons.person,
                    inactiveIcon: Icons.person_outline,
                    label: 'Me',
                    isSelected: selectedIndex == 4,
                    onTap: () => _selectTab(context, ref, 4),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _selectTab(BuildContext context, WidgetRef ref, int index) {
    const paths = ['/', '/shop', '/cart', '/wishlist', '/profile'];
    ref.read(navigationStateProvider.notifier).setSelectedTab(index);
    if (kIsWeb) context.go(paths[index]);
  }
}

/// Individual navigation item widget
class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.activeIcon,
    required this.inactiveIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.badgeCount,
  });

  final IconData activeIcon;
  final IconData inactiveIcon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final int? badgeCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Unselected items should always be white per design request.
    final iconColor = isSelected ? AppDesignSystem.primary : Colors.white;
    final textColor = isSelected ? AppDesignSystem.primary : Colors.white;

    return Expanded(
      child: Semantics(
        label: '$label tab${badgeCount != null && badgeCount! > 0 ? ", $badgeCount items" : ""}',
        selected: isSelected,
        button: true,
        hint: 'Double tap to open $label tab',
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.transparent : (isDark ? Colors.black.withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.2)),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: _buildIconWithBadge(iconColor),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                      color: textColor,
                      shadows: [
                        Shadow(
                          color: textColor == Colors.white ? Colors.black : Colors.white,
                          offset: const Offset(0.5, 0.5),
                          blurRadius: 1.0,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
          ),
        ),
      ),
    );
  }

  Widget _buildIconWithBadge(Color iconColor) {
    final icon = Icon(
      isSelected ? activeIcon : inactiveIcon,
      color: iconColor,
      size: 22,
    );

    if (badgeCount == null || badgeCount! <= 0) {
      return icon;
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        icon,
        Positioned(
          right: -6,
          top: -6,
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: const BoxDecoration(
              color: AppDesignSystem.tertiary, // Red badge
              shape: BoxShape.circle,
            ),
            constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
            child: Text(
              badgeCount! > 99 ? '99+' : badgeCount.toString(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }
}
