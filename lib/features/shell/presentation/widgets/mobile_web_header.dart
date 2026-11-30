import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/shared/widgets/app_logo.dart';

/// Responsive mobile-web storefront navigation.
///
/// This is deliberately different from the native app's bottom tab bar:
/// mobile browsers get a website header, search entry point, category links,
/// and a slide-in shopping menu.
class MobileWebHeader extends ConsumerWidget {
  const MobileWebHeader({super.key});

  static const _categories = <(String, String)>[
    ('New arrivals', '/products/new-arrivals'),
    ('Women', '/products/women'),
    ('Men', '/products/men'),
    ('Habesha', '/products/habesha'),
    ('Clothing', '/products/clothing'),
    ('Shoes', '/products/shoes'),
    ('Bags', '/products/bags'),
    ('Jewelry', '/products/jewelry'),
    ('Accessories', '/products/accessories'),
    ('Sale', '/products/sale'),
  ];

  void _openMenu(BuildContext context) {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close navigation menu',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return Align(
          alignment: Alignment.centerLeft,
          child: Material(
            color: Colors.white,
            child: SafeArea(
              child: SizedBox(
                width: MediaQuery.sizeOf(dialogContext).width * 0.86,
                height: double.infinity,
                child: _MobileWebMenu(categories: _categories),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final slide = Tween<Offset>(
          begin: const Offset(-1, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
        return SlideTransition(position: slide, child: child);
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartCount = ref.watch(cartProviderNotifier).items.length;
    final wishlistCount = ref.watch(wishlistProvider).items.length;
    final user = ref.watch(authServiceProvider).user;

    return Material(
      color: Colors.white,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            color: Colors.black,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: const Text(
              'AUTHENTIC ETHIOPIAN STYLE  •  MODERN FASHION  •  SHOP MUDAY',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Open shopping menu',
                  onPressed: () => _openMenu(context),
                  icon: const Icon(Icons.menu_rounded, size: 25),
                ),
                Expanded(
                  child: InkWell(
                    onTap: () => context.go('/'),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppLogo(height: 27),
                        const SizedBox(width: 6),
                        const Text(
                          'MUDAY',
                          style: TextStyle(
                            color: Color(0xFF171717),
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _HeaderAction(
                  icon: Icons.person_outline,
                  label: 'Account',
                  onTap: () => context.go(user == null ? '/login' : '/profile'),
                ),
                _HeaderAction(
                  icon: Icons.favorite_border,
                  label: 'Wishlist',
                  count: wishlistCount,
                  onTap: () => context.go('/wishlist'),
                ),
                _HeaderAction(
                  icon: Icons.shopping_bag_outlined,
                  label: 'Bag',
                  count: cartCount,
                  onTap: () => context.go('/cart'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
            child: InkWell(
              onTap: () => context.go('/search'),
              borderRadius: BorderRadius.circular(5),
              child: Container(
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 13),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F5F3),
                  border: Border.all(color: const Color(0xFFE5E5E2)),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.search, size: 19, color: Color(0xFF555555)),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Search products, brands and categories',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Color(0xFF777777), fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(
            height: 38,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 22),
              itemBuilder: (context, index) {
                final category = _categories[index];
                return Center(
                  child: InkWell(
                    onTap: () => context.go(category.$2),
                    child: Text(
                      category.$1.toUpperCase(),
                      style: const TextStyle(
                        color: Color(0xFF292929),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.55,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFECECE9)),
        ],
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.count = 0,
  });

  final IconData icon;
  final String label;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: label,
      visualDensity: VisualDensity.compact,
      onPressed: onTap,
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text(count > 99 ? '99+' : '$count'),
        child: Icon(icon, size: 21, color: const Color(0xFF202020)),
      ),
    );
  }
}

class _MobileWebMenu extends ConsumerWidget {
  const _MobileWebMenu({required this.categories});

  final List<(String, String)> categories;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authServiceProvider);
    final user = auth.user;

    void navigate(String path) {
      final router = GoRouter.of(context);
      Navigator.of(context).pop();
      router.go(path);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 8, 14),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'MUDAY',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Close menu',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
          child: Text(
            user == null ? 'WELCOME TO MUDAY' : 'HELLO, ${user.email.split('@').first.toUpperCase()}',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
              color: Color(0xFF777777),
            ),
          ),
        ),
        if (user == null)
          ListTile(
            title: const Text('Sign in / Create account'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 14),
            onTap: () => navigate('/login'),
          ),
        Expanded(
          child: ListView(
            children: [
              for (final category in categories)
                ListTile(
                  dense: true,
                  title: Text(
                    category.$1,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: const Icon(Icons.chevron_right, size: 18),
                  onTap: () => navigate(category.$2),
                ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text('My account'),
                onTap: () => navigate(user == null ? '/login' : '/profile'),
              ),
              ListTile(
                leading: const Icon(Icons.receipt_long_outlined),
                title: const Text('My orders'),
                onTap: () => navigate('/orders'),
              ),
              ListTile(
                leading: const Icon(Icons.support_agent_outlined),
                title: const Text('Help & support'),
                onTap: () => navigate('/help'),
              ),
              if (user != null)
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text('Sign out'),
                  onTap: () async {
                    Navigator.of(context).pop();
                    await ref.read(authServiceProvider.notifier).logout();
                  },
                ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.all(18),
          child: Text(
            'Discover Ethiopian heritage and contemporary style.',
            style: TextStyle(color: Color(0xFF777777), fontSize: 12),
          ),
        ),
      ],
    );
  }
}
