import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/features/shell/presentation/providers/navigation_provider.dart';
import 'package:zemen/shared/widgets/app_logo.dart';

/// Modern web header featuring a top announcement bar, a main header with
/// brand logo, desktop search bar, user account menu, wishlist and shopping bag,
/// and a horizontal category navigation bar.
class ModernWebHeader extends ConsumerStatefulWidget {
  final int selectedIndex;
  final ValueChanged<int>? onTabSelected;

  const ModernWebHeader({
    super.key,
    required this.selectedIndex,
    this.onTabSelected,
  });

  @override
  ConsumerState<ModernWebHeader> createState() => _ModernWebHeaderState();
}

class _ModernWebHeaderState extends ConsumerState<ModernWebHeader> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _submitSearch(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    context.go('/search?q=${Uri.encodeComponent(trimmed)}');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final authState = ref.watch(authServiceProvider);
    final user = authState.user;
    final cartState = ref.watch(cartProviderNotifier);
    final cartCount = cartState.items.length;
    final wishlistCount = ref.watch(wishlistProvider).items.length;

    final headerBg = isDark
        ? AppDesignSystem.darkSurface
        : AppDesignSystem.surface;
    final borderSubtle = isDark
        ? AppDesignSystem.darkOutline.withValues(alpha: 0.2)
        : AppDesignSystem.outline.withValues(alpha: 0.25);
    final onSurfaceColor = isDark
        ? AppDesignSystem.darkOnSurface
        : AppDesignSystem.onSurface;

    return Container(
      decoration: BoxDecoration(
        color: headerBg,
        border: Border(bottom: BorderSide(color: borderSubtle, width: 1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── 1. Top Announcement Bar ─────────────────────────────────────────
          _TopAnnouncementBar(isDark: isDark),

          // ── 2. Main Navigation Bar ──────────────────────────────────────────
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: WebLayout.contentMaxWidth,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    // Brand Logo
                    InkWell(
                      onTap: () {
                        widget.onTabSelected?.call(0);
                        ref
                            .read(navigationStateProvider.notifier)
                            .setSelectedTab(0);
                      },
                      borderRadius: BorderRadius.circular(6),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            AppLogo(height: 34),
                            const SizedBox(width: 8),
                            Text(
                              'MUDAY',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 2.2,
                                color: onSurfaceColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(width: 32),

                    // Centered Search Bar
                    Expanded(
                      child: Container(
                        height: 44,
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : AppDesignSystem.surfaceVariant,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: borderSubtle,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            const SizedBox(width: 14),
                            Icon(
                              Icons.search,
                              size: 20,
                              color: isDark
                                  ? Colors.white70
                                  : AppDesignSystem.warmBrown.withValues(alpha: 0.7),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                focusNode: _searchFocusNode,
                                onSubmitted: _submitSearch,
                                textInputAction: TextInputAction.search,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: onSurfaceColor,
                                ),
                                decoration: InputDecoration(
                                  hintText:
                                      'Search for dresses, habesha kemis, leather crafts, jewelry...',
                                  hintStyle: TextStyle(
                                    fontSize: 13,
                                    color: isDark
                                        ? Colors.white38
                                        : Colors.black38,
                                    letterSpacing: 0.2,
                                  ),
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                ),
                              ),
                            ),
                            if (_searchController.text.isNotEmpty)
                              IconButton(
                                icon: const Icon(Icons.close, size: 16),
                                onPressed: () {
                                  setState(() {
                                    _searchController.clear();
                                  });
                                },
                              ),
                            Container(
                              height: 34,
                              margin: const EdgeInsets.only(right: 5),
                              child: ElevatedButton(
                                onPressed: () =>
                                    _submitSearch(_searchController.text),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppDesignSystem.primary,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                ),
                                child: const Text(
                                  'Search',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(width: 32),

                    // Right Utilities (Account, Wishlist, Bag)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Account
                        _UserAccountMenu(
                          user: user,
                          onTabSelected: widget.onTabSelected,
                        ),

                        const SizedBox(width: 18),

                        // Wishlist Button
                        _HeaderIconButton(
                          icon: Icons.favorite_border,
                          activeIcon: Icons.favorite,
                          label: 'Wishlist',
                          badgeCount: wishlistCount,
                          isSelected: widget.selectedIndex == 3,
                          onTap: () {
                            widget.onTabSelected?.call(3);
                            ref
                                .read(navigationStateProvider.notifier)
                                .setSelectedTab(3);
                          },
                        ),

                        const SizedBox(width: 18),

                        // Shopping Bag Button
                        _HeaderIconButton(
                          icon: Icons.shopping_bag_outlined,
                          activeIcon: Icons.shopping_bag,
                          label: 'Bag',
                          badgeCount: cartCount,
                          isSelected: widget.selectedIndex == 2,
                          subtotal: cartState.subtotal > 0
                              ? 'ETB ${cartState.subtotal.toStringAsFixed(0)}'
                              : null,
                          onTap: () {
                            widget.onTabSelected?.call(2);
                            ref
                                .read(navigationStateProvider.notifier)
                                .setSelectedTab(2);
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          Divider(height: 1, thickness: 1, color: borderSubtle),

          // ── 3. Category Navigation Strip ────────────────────────────────────
          _CategoryNavigationStrip(
            selectedIndex: widget.selectedIndex,
            onTabSelected: widget.onTabSelected,
          ),
        ],
      ),
    );
  }
}

/// Slim top announcement bar with rotating marquee and quick utility links.
class _TopAnnouncementBar extends StatelessWidget {
  final bool isDark;

  const _TopAnnouncementBar({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.black,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 7),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: WebLayout.contentMaxWidth,
          ),
          child: Row(
            children: [
              // Promo Badge & Announcement
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppDesignSystem.warmGold,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'LIMITED TIME',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  '🇪🇹 CELEBRATE ETHIOPIAN HERITAGE • FREE DELIVERY ON ORDERS OVER ETB 2,500 • WORLDWIDE SHIPPING AVAILABLE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),

              // Secondary Quick Links
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _TopLink(
                    label: 'Size Guide',
                    onTap: () => context.go('/size-guide'),
                  ),
                  const _TopLinkDivider(),
                  _TopLink(
                    label: 'Help & FAQ',
                    onTap: () => context.go('/help'),
                  ),
                  const _TopLinkDivider(),
                  _TopLink(
                    label: 'Track Order',
                    onTap: () => context.go('/orders'),
                  ),
                  const _TopLinkDivider(),
                  const Text(
                    'ETB (ብር)',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopLink extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _TopLink({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _TopLinkDivider extends StatelessWidget {
  const _TopLinkDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 11,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      color: Colors.white24,
    );
  }
}

/// User account dropdown or Sign In link.
class _UserAccountMenu extends ConsumerWidget {
  final dynamic user;
  final ValueChanged<int>? onTabSelected;

  const _UserAccountMenu({
    required this.user,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onSurfaceColor = isDark
        ? AppDesignSystem.darkOnSurface
        : AppDesignSystem.onSurface;

    if (user == null) {
      return InkWell(
        onTap: () => context.go('/login'),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.person_outline, size: 22, color: onSurfaceColor),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Sign In',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: onSurfaceColor,
                    ),
                  ),
                  Text(
                    'or Register',
                    style: TextStyle(
                      fontSize: 10,
                      color: onSurfaceColor.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    // Authenticated User Menu
    final displayName = (user.email as String? ?? 'User').split('@').first;

    return PopupMenuButton<String>(
      offset: const Offset(0, 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      tooltip: 'Account Menu',
      onSelected: (value) async {
        switch (value) {
          case 'profile':
            onTabSelected?.call(4);
            ref.read(navigationStateProvider.notifier).setSelectedTab(4);
            break;
          case 'orders':
            context.go('/orders');
            break;
          case 'settings':
            context.go('/settings');
            break;
          case 'admin_products':
            context.go('/admin/product-management');
            break;
          case 'admin_users':
            context.go('/admin/user-management');
            break;
          case 'logout':
            await ref.read(authServiceProvider.notifier).logout();
            break;
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Signed in as',
                style: TextStyle(fontSize: 11, color: Colors.grey[600]),
              ),
              Text(
                user.email ?? '',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const Divider(),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'profile',
          child: Row(
            children: [
              Icon(Icons.person_outline, size: 18),
              SizedBox(width: 10),
              Text('My Account'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'orders',
          child: Row(
            children: [
              Icon(Icons.receipt_long_outlined, size: 18),
              SizedBox(width: 10),
              Text('My Orders'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'settings',
          child: Row(
            children: [
              Icon(Icons.settings_outlined, size: 18),
              SizedBox(width: 10),
              Text('Settings'),
            ],
          ),
        ),
        if (user.isAdmin == true) ...[
          const PopupMenuDivider(),
          const PopupMenuItem(
            value: 'admin_products',
            child: Row(
              children: [
                Icon(Icons.inventory_2_outlined, size: 18),
                SizedBox(width: 10),
                Text('Manage Products'),
              ],
            ),
          ),
          const PopupMenuItem(
            value: 'admin_users',
            child: Row(
              children: [
                Icon(Icons.manage_accounts_outlined, size: 18),
                SizedBox(width: 10),
                Text('Manage Users'),
              ],
            ),
          ),
        ],
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'logout',
          child: Row(
            children: [
              Icon(Icons.logout, size: 18, color: Colors.redAccent),
              SizedBox(width: 10),
              Text('Sign Out', style: TextStyle(color: Colors.redAccent)),
            ],
          ),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: AppDesignSystem.primary,
              child: Text(
                displayName.substring(0, 1).toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Hi, $displayName',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: onSurfaceColor,
                  ),
                ),
                Text(
                  user.isSeller == true ? 'Seller Account' : 'My Account',
                  style: TextStyle(
                    fontSize: 10,
                    color: onSurfaceColor.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 4),
            Icon(Icons.keyboard_arrow_down, size: 16, color: onSurfaceColor),
          ],
        ),
      ),
    );
  }
}

/// Navigation utility icon button with badge and hover support.
class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badgeCount;
  final bool isSelected;
  final String? subtotal;
  final VoidCallback onTap;

  const _HeaderIconButton({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.badgeCount,
    required this.isSelected,
    this.subtotal,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onSurfaceColor = isDark
        ? AppDesignSystem.darkOnSurface
        : AppDesignSystem.onSurface;
    final activeColor = AppDesignSystem.primary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  isSelected ? activeIcon : icon,
                  size: 22,
                  color: isSelected ? activeColor : onSurfaceColor,
                ),
                if (badgeCount > 0)
                  Positioned(
                    top: -6,
                    right: -8,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      constraints: const BoxConstraints(
                        minWidth: 17,
                        minHeight: 17,
                      ),
                      decoration: BoxDecoration(
                        color: AppDesignSystem.primary,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isDark ? Colors.black : Colors.white,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        badgeCount > 99 ? '99+' : '$badgeCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected ? activeColor : onSurfaceColor,
                  ),
                ),
                if (subtotal != null)
                  Text(
                    subtotal!,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: onSurfaceColor.withValues(alpha: 0.7),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Horizontal category navigation strip below the main header.
class _CategoryNavigationStrip extends ConsumerWidget {
  final int selectedIndex;
  final ValueChanged<int>? onTabSelected;

  const _CategoryNavigationStrip({
    required this.selectedIndex,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onSurfaceColor = isDark
        ? AppDesignSystem.darkOnSurface
        : AppDesignSystem.onSurface;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: WebLayout.contentMaxWidth,
        ),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              // The tab strip scrolls when the tabs do not fit, so a narrow
              // desktop window never overflows.
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      // All items
              _CategoryTabItem(
                title: 'HOME',
                isSelected: selectedIndex == 0,
                onTap: () {
                  onTabSelected?.call(0);
                  ref.read(navigationStateProvider.notifier).setSelectedTab(0);
                },
              ),
              _CategoryTabItem(
                title: 'ALL CATEGORIES',
                isSelected: selectedIndex == 1,
                onTap: () {
                  onTabSelected?.call(1);
                  ref.read(navigationStateProvider.notifier).setSelectedTab(1);
                },
              ),
              _CategoryTabItem(
                title: 'HABESHA KEMIS',
                onTap: () => context.go('/products/habesha-kemis'),
              ),
              _CategoryTabItem(
                title: 'CHIFFON DRESSES',
                onTap: () => context.go('/products/chiffon'),
              ),
              _CategoryTabItem(
                title: 'HANDCRAFTED LEATHER',
                onTap: () => context.go('/products/leather'),
              ),
              _CategoryTabItem(
                title: 'TRADITIONAL JEWELRY',
                onTap: () => context.go('/products/jewelry'),
              ),
              _CategoryTabItem(
                title: 'NEW ARRIVALS',
                badgeText: 'NEW',
                badgeColor: AppDesignSystem.primary,
                onTap: () => context.go('/products/new-arrivals'),
              ),
              _CategoryTabItem(
                title: 'SALE',
                isHighlighted: true,
                badgeText: 'HOT',
                badgeColor: Colors.redAccent,
                onTap: () => context.go('/products/flash-sales'),
              ),
              _CategoryTabItem(
                title: 'TRENDING',
                onTap: () => context.go('/products/trending'),
              ),

                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Quick customer link
              InkWell(
                onTap: () => context.go('/help'),
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.support_agent_outlined,
                        size: 16,
                        color: onSurfaceColor.withValues(alpha: 0.7),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Customer Care',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: onSurfaceColor.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryTabItem extends StatelessWidget {
  final String title;
  final bool isSelected;
  final bool isHighlighted;
  final String? badgeText;
  final Color? badgeColor;
  final VoidCallback onTap;

  const _CategoryTabItem({
    required this.title,
    this.isSelected = false,
    this.isHighlighted = false,
    this.badgeText,
    this.badgeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final defaultColor = isDark
        ? AppDesignSystem.darkOnSurface
        : AppDesignSystem.onSurface;

    Color textColor = defaultColor;
    if (isHighlighted) {
      textColor = Colors.redAccent;
    } else if (isSelected) {
      textColor = AppDesignSystem.primary;
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: isSelected
              ? Border(
                  bottom: BorderSide(
                    color: AppDesignSystem.primary,
                    width: 2.5,
                  ),
                )
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                letterSpacing: 0.8,
                color: textColor,
              ),
            ),
            if (badgeText != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 1.5,
                ),
                decoration: BoxDecoration(
                  color: badgeColor ?? AppDesignSystem.primary,
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Text(
                  badgeText!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
