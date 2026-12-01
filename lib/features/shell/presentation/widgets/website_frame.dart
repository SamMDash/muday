import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/mobile_web_header.dart';
import 'package:zemen/features/shell/presentation/widgets/modern_web_header.dart';

/// Application-level web storefront frame.
///
/// Keeping this above the router's page Navigator ensures every browser URL
/// (home, collections, products, cart, account, etc.) receives the same
/// website navigation. Native Android/iOS routes never use this frame.
class WebsiteFrame extends StatelessWidget {
  const WebsiteFrame({super.key, required this.router, required this.child});

  final GoRouter router;
  final Widget child;

  static const _sectionPaths = <String>[
    '/',
    '/shop',
    '/cart',
    '/wishlist',
    '/profile',
  ];

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return child;

    return ValueListenableBuilder<RouteInformation>(
      valueListenable: router.routeInformationProvider,
      builder: (context, routeInformation, _) {
        final location = routeInformation.uri.path;
        final selectedIndex = switch (location) {
          '/shop' || '/products' || '/search' => 1,
          '/cart' => 2,
          '/wishlist' => 3,
          '/profile' || '/orders' || '/settings' => 4,
          _ => 0,
        };
        final isDesktop = WebLayout.isDesktopWeb(context);

        // Back-office workflows retain their dedicated workspace rather than
        // being wrapped in consumer storefront navigation.
        final isBackOffice = location.startsWith('/admin') ||
            location.startsWith('/manage') ||
            location.startsWith('/seller/dashboard') ||
            location == '/add-product' ||
            location.startsWith('/edit-product');

        if (isBackOffice || location == '/loading') return child;

        return InheritedGoRouter(
          goRouter: router,
          child: Column(
            children: [
              if (isDesktop)
                ModernWebHeader(
                  selectedIndex: selectedIndex,
                  onTabSelected: (index) {
                    if (index >= 0 && index < _sectionPaths.length) {
                      router.go(_sectionPaths[index]);
                    }
                  },
                )
              else
                const MobileWebHeader(),
              Expanded(child: child),
            ],
          ),
        );
      },
    );
  }
}
