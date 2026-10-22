import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/shared/widgets/app_logo.dart';

/// A footer component shown on desktop web below page content.
/// Strictly reuses existing theme colors and design tokens.
class WebFooter extends StatelessWidget {
  const WebFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark
        ? AppDesignSystem.darkSurfaceContainer
        : AppDesignSystem.surfaceContainer;
    final textColor = isDark
        ? AppDesignSystem.darkOnSurface
        : AppDesignSystem.onSurface;
    final mutedColor = isDark
        ? AppDesignSystem.darkOnSurfaceVariant
        : AppDesignSystem.onSurfaceVariant;
    final dividerColor = isDark
        ? AppDesignSystem.darkOutline
        : AppDesignSystem.outline;

    return Container(
      color: bgColor,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Divider(color: dividerColor, height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Brand column
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppLogo(height: 24),
                      const SizedBox(height: 10),
                      Text(
                        'Authentic Ethiopian fashion & crafts,\ndelivered to your doorstep.',
                        style: TextStyle(
                          color: mutedColor,
                          fontSize: 12,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 32),

                // Shop links
                Expanded(
                  child: _FooterColumn(
                    title: 'Shop',
                    links: [
                      _FooterLink('Home', () => context.go('/home')),
                      _FooterLink('Browse Shop', () => context.go('/home')),
                      _FooterLink('Wishlist', () => context.go('/home')),
                      _FooterLink('My Bag', () => context.go('/home')),
                    ],
                    textColor: textColor,
                    mutedColor: mutedColor,
                  ),
                ),

                // Help links
                Expanded(
                  child: _FooterColumn(
                    title: 'Help',
                    links: [
                      _FooterLink('Help Center', () => context.push('/help')),
                      _FooterLink('Contact', () => context.push('/help')),
                      _FooterLink('Size Guide', () => context.push('/size-guide')),
                    ],
                    textColor: textColor,
                    mutedColor: mutedColor,
                  ),
                ),

                // Legal links
                Expanded(
                  child: _FooterColumn(
                    title: 'Legal',
                    links: [
                      _FooterLink('Terms of Use',
                          () => context.push('/legal/terms-of-service')),
                      _FooterLink('Privacy Policy',
                          () => context.push('/legal/privacy-policy')),
                    ],
                    textColor: textColor,
                    mutedColor: mutedColor,
                  ),
                ),
              ],
            ),
          ),
          Divider(color: dividerColor, height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 12),
            child: Row(
              children: [
                Text(
                  '© 2026 MUDAY. All rights reserved.',
                  style: TextStyle(color: mutedColor, fontSize: 11),
                ),
                const Spacer(),
                Text(
                  '🇪🇹 Ethiopian Fashion Platform',
                  style: TextStyle(
                    color: AppDesignSystem.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FooterColumn extends StatelessWidget {
  final String title;
  final List<_FooterLink> links;
  final Color textColor;
  final Color mutedColor;

  const _FooterColumn({
    required this.title,
    required this.links,
    required this.textColor,
    required this.mutedColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: TextStyle(
            color: textColor,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 10),
        ...links.map(
          (link) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: link.onTap,
              child: Text(
                link.label,
                style: TextStyle(
                  color: mutedColor,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FooterLink {
  final String label;
  final VoidCallback onTap;
  const _FooterLink(this.label, this.onTap);
}
