import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/shell/presentation/providers/navigation_provider.dart';
import 'package:zemen/shared/widgets/app_logo.dart';

/// Persistent left sidebar navigation for the desktop web layout.
/// Strictly reuses the same colors, asset patterns, and state as [ShellNavigation].
class WebSidebarNavigation extends ConsumerWidget {
  const WebSidebarNavigation({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final navigationState = ref.watch(navigationStateProvider);
    final selectedIndex = navigationState.selectedTabIndex;
    final cartCount = ref.watch(cartProviderNotifier).items.length;
    final wishlistCount = ref.watch(wishlistProvider).items.length;
    final authState = ref.watch(authServiceProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final sidebarBg = isDark
        ? AppDesignSystem.darkSurface.withValues(alpha: 0.9)
        : Colors.white.withValues(alpha: 0.9);

    return SizedBox(
      width: 220,
      child: Material(
        elevation: 8.0,
        color: sidebarBg,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Exact same Ethiopian pattern asset as mobile shell navigation
            Positioned.fill(
              child: Image.asset(
                'assets/images/ethiopattern.png',
                fit: BoxFit.cover,
              ),
            ),
            // Veil overlay matching shell_navigation
            Positioned.fill(
              child: Container(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.85)
                    : Colors.black.withValues(alpha: 0.75),
              ),
            ),
            SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Logo area
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 16, 16),
                    child: AppLogo(height: 32, color: Colors.white),
                  ),
                  Divider(
                    color: Colors.white.withValues(alpha: 0.2),
                    height: 1,
                  ),
                  const SizedBox(height: 12),

                  // Nav items
                  _SidebarItem(
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home,
                    label: 'Home',
                    index: 0,
                    selectedIndex: selectedIndex,
                  ),
                  _SidebarItem(
                    icon: Icons.storefront_outlined,
                    activeIcon: Icons.storefront,
                    label: 'Shop',
                    index: 1,
                    selectedIndex: selectedIndex,
                  ),
                  _SidebarItem(
                    icon: Icons.shopping_bag_outlined,
                    activeIcon: Icons.shopping_bag,
                    label: 'Bag',
                    index: 2,
                    badgeCount: cartCount,
                    selectedIndex: selectedIndex,
                  ),
                  _SidebarItem(
                    icon: Icons.favorite_border,
                    activeIcon: Icons.favorite,
                    label: 'Wishlist',
                    index: 3,
                    badgeCount: wishlistCount,
                    selectedIndex: selectedIndex,
                  ),
                  _SidebarItem(
                    icon: Icons.person_outline,
                    activeIcon: Icons.person,
                    label: 'Me',
                    index: 4,
                    selectedIndex: selectedIndex,
                  ),

                  const Spacer(),
                  Divider(
                    color: Colors.white.withValues(alpha: 0.2),
                    height: 1,
                  ),

                  // Search link
                  InkWell(
                    onTap: () => context.push('/search'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.search,
                            color: Colors.white.withValues(alpha: 0.85),
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Search',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // User section
                  if (authState.user != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: AppDesignSystem.primary,
                              child: Text(
                                (authState.user?.email ?? 'U')
                                    .substring(0, 1)
                                    .toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    authState.user?.email.split('@').first ?? '',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    authState.user?.isSeller == true
                                        ? 'Seller'
                                        : 'Buyer',
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.6),
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
                      child: TextButton(
                        onPressed: () => context.push('/login'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppDesignSystem.primary,
                          padding: EdgeInsets.zero,
                          alignment: Alignment.centerLeft,
                        ),
                        child: const Text(
                          'Sign In',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarItem extends ConsumerWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int index;
  final int selectedIndex;
  final int? badgeCount;

  const _SidebarItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.index,
    required this.selectedIndex,
    this.badgeCount,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSelected = index == selectedIndex;
    final iconColor = isSelected ? AppDesignSystem.primary : Colors.white;
    final textColor = isSelected ? AppDesignSystem.primary : Colors.white;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            ref.read(navigationStateProvider.notifier).setSelectedTab(index);
          },
          borderRadius: BorderRadius.circular(8),
          hoverColor: Colors.white.withValues(alpha: 0.1),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? Colors.white.withValues(alpha: 0.15)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              border: isSelected
                  ? Border(
                      left: BorderSide(
                        color: AppDesignSystem.primary,
                        width: 3.5,
                      ),
                    )
                  : null,
            ),
            child: Row(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      isSelected ? activeIcon : inactiveIcon(icon),
                      color: iconColor,
                      size: 22,
                    ),
                    if (badgeCount != null && badgeCount! > 0)
                      Positioned(
                        top: -5,
                        right: -7,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          decoration: const BoxDecoration(
                            color: AppDesignSystem.tertiary,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            badgeCount! > 99 ? '99+' : '$badgeCount',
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
                ),
                const SizedBox(width: 14),
                Text(
                  label,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData inactiveIcon(IconData defaultIcon) => defaultIcon;
}
