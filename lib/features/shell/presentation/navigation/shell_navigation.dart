import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/shell/presentation/providers/navigation_provider.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/core/design/muday_brand_tokens.dart';
import 'package:zemen/core/localization/app_localizations.dart';

/// Floating, theme-aware navigation dock for the primary app destinations.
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
    final l10n = AppLocalization.of(context)!;

    final dockFill = isDark
        ? MudayBrandTokens.darkElevated.withValues(alpha: 0.88)
        : MudayBrandTokens.porcelain.withValues(alpha: 0.88);
    final borderColor = isDark
        ? MudayBrandTokens.champagne.withValues(alpha: 0.18)
        : MudayBrandTokens.bronze.withValues(alpha: 0.16);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
        // Scaffold gives bottomNavigationBar a loose vertical constraint.
        // A plain Center expands to the available height, reserving the whole
        // screen for the dock and leaving the page body with zero height.
        // heightFactor keeps this floating dock at its intrinsic height.
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: dockFill,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: borderColor, width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isDark ? 0.24 : 0.10),
                        blurRadius: 24,
                        spreadRadius: 1,
                        offset: const Offset(0, 8),
                      ),
                      if (!isDark)
                        BoxShadow(
                          color: Colors.white.withValues(alpha: 0.72),
                          blurRadius: 1,
                          offset: const Offset(0, 1),
                        ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _NavItem(
                          activeIcon: Icons.home_rounded,
                          inactiveIcon: Icons.home_outlined,
                          label: l10n.home,
                          isSelected: selectedIndex == 0,
                          isDark: isDark,
                          onTap: () => _selectTab(context, ref, 0),
                        ),
                        _NavItem(
                          activeIcon: Icons.storefront_rounded,
                          inactiveIcon: Icons.storefront_outlined,
                          label: l10n.shop,
                          isSelected: selectedIndex == 1,
                          isDark: isDark,
                          onTap: () => _selectTab(context, ref, 1),
                        ),
                        _NavItem(
                          activeIcon: Icons.shopping_bag_rounded,
                          inactiveIcon: Icons.shopping_bag_outlined,
                          label: l10n.cart,
                          isSelected: selectedIndex == 2,
                          isDark: isDark,
                          badgeCount: cartItemsCount,
                          onTap: () => _selectTab(context, ref, 2),
                        ),
                        _NavItem(
                          activeIcon: Icons.favorite_rounded,
                          inactiveIcon: Icons.favorite_border_rounded,
                          label: l10n.wishlist,
                          isSelected: selectedIndex == 3,
                          isDark: isDark,
                          badgeCount: wishlistItemsCount,
                          onTap: () => _selectTab(context, ref, 3),
                        ),
                        _NavItem(
                          activeIcon: Icons.person_rounded,
                          inactiveIcon: Icons.person_outline_rounded,
                          label: l10n.profile,
                          isSelected: selectedIndex == 4,
                          isDark: isDark,
                          onTap: () => _selectTab(context, ref, 4),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _selectTab(BuildContext context, WidgetRef ref, int index) {
    const paths = ['/', '/shop', '/cart', '/wishlist', '/profile'];
    ref.read(navigationStateProvider.notifier).setSelectedTab(index);
    if (kIsWeb) context.go(paths[index]);
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.activeIcon,
    required this.inactiveIcon,
    required this.label,
    required this.isSelected,
    required this.isDark,
    required this.onTap,
    this.badgeCount,
  });

  final IconData activeIcon;
  final IconData inactiveIcon;
  final String label;
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;
  final int? badgeCount;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalization.of(context)!;
    final inactiveColor = isDark
        ? MudayBrandTokens.darkMuted
        : MudayBrandTokens.mutedInk;
    final activeColor = isDark
        ? MudayBrandTokens.champagne
        : MudayBrandTokens.bronze;
    final selectedFill = isDark
        ? MudayBrandTokens.champagne.withValues(alpha: 0.13)
        : MudayBrandTokens.antiqueGold.withValues(alpha: 0.12);

    return Expanded(
      child: Semantics(
        label: '$label ${l10n.tab}${badgeCount != null && badgeCount! > 0 ? ", $badgeCount ${l10n.items}" : ""}',
        selected: isSelected,
        button: true,
        hint: '${l10n.openTabHint} $label',
        child: Tooltip(
          message: label,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(24),
              splashColor: activeColor.withValues(alpha: 0.12),
              highlightColor: activeColor.withValues(alpha: 0.06),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                constraints: const BoxConstraints(minHeight: 54),
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
                decoration: BoxDecoration(
                  color: isSelected ? selectedFill : Colors.transparent,
                  borderRadius: BorderRadius.circular(23),
                  border: isSelected
                      ? Border.all(color: activeColor.withValues(alpha: 0.20))
                      : null,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedScale(
                      scale: isSelected ? 1.06 : 1,
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOut,
                      child: _buildIconWithBadge(
                        isSelected ? activeColor : inactiveColor,
                      ),
                    ),
                    const SizedBox(height: 3),
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOut,
                      style: TextStyle(
                        fontSize: 10,
                        height: 1.1,
                        letterSpacing: 0.1,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected ? activeColor : inactiveColor,
                      ),
                      child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ],
                ),
              ),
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
      size: 21,
    );

    if (badgeCount == null || badgeCount! <= 0) return icon;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        icon,
        Positioned(
          right: -9,
          top: -7,
          child: Container(
            constraints: const BoxConstraints(minWidth: 15, minHeight: 15),
            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
            decoration: BoxDecoration(
              color: MudayBrandTokens.copper,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isDark
                    ? MudayBrandTokens.darkElevated
                    : MudayBrandTokens.porcelain,
                width: 1.5,
              ),
            ),
            child: Text(
              badgeCount! > 99 ? '99+' : badgeCount.toString(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 8,
                height: 1.2,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
