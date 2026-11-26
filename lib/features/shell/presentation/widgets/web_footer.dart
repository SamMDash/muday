import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/shared/widgets/app_logo.dart';

/// Modern web footer component for desktop layouts.
/// Features customer service links, category shortcuts, brand guarantees,
/// newsletter signup, payment methods, and legal disclosures.
class WebFooter extends StatefulWidget {
  const WebFooter({super.key});

  @override
  State<WebFooter> createState() => _WebFooterState();
}

class _WebFooterState extends State<WebFooter> {
  final TextEditingController _emailController = TextEditingController();
  bool _subscribed = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _handleSubscribe() {
    if (_emailController.text.trim().isNotEmpty) {
      setState(() {
        _subscribed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark
        ? AppDesignSystem.darkSurface
        : AppDesignSystem.heading;
    const textColor = Colors.white;
    final mutedColor = Colors.white.withValues(alpha: 0.65);
    final dividerColor = Colors.white.withValues(alpha: 0.12);

    return Container(
      color: bgColor,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── 1. Value Props Strip ──────────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 32),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: dividerColor)),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: WebLayout.contentMaxWidth,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _FeatureBadge(
                      icon: Icons.verified_outlined,
                      title: 'AUTHENTIC HERITAGE',
                      subtitle: 'Direct from Ethiopian artisan masters',
                    ),
                    _FeatureBadge(
                      icon: Icons.local_shipping_outlined,
                      title: 'GLOBAL SHIPPING',
                      subtitle: 'Fast worldwide & national delivery',
                    ),
                    _FeatureBadge(
                      icon: Icons.shield_outlined,
                      title: 'SECURE COMMERCE',
                      subtitle: 'Protected escrow & verified sellers',
                    ),
                    _FeatureBadge(
                      icon: Icons.support_agent_outlined,
                      title: '24/7 SUPPORT',
                      subtitle: 'Dedicated customer assistance',
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── 2. Newsletter Signup Bar ───────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 32),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: dividerColor)),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: WebLayout.contentMaxWidth,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'JOIN THE MUDAY CIRCLE',
                            style: TextStyle(
                              color: textColor,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Sign up for exclusive drops, artisan spotlights, and 10% off your next purchase.',
                            style: TextStyle(
                              color: mutedColor,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 32),
                    Expanded(
                      flex: 4,
                      child: _subscribed
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: Colors.greenAccent),
                              ),
                              child: const Row(
                                children: [
                                  Icon(
                                    Icons.check_circle,
                                    color: Colors.greenAccent,
                                    size: 18,
                                  ),
                                  SizedBox(width: 10),
                                  Text(
                                    'Thank you for subscribing! Check your inbox soon.',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: Colors.white.withValues(alpha: 0.2),
                                      ),
                                    ),
                                    child: TextField(
                                      controller: _emailController,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: 'Enter your email address',
                                        hintStyle: TextStyle(
                                          color: Colors.white.withValues(alpha: 0.4),
                                          fontSize: 13,
                                        ),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 12,
                                        ),
                                        border: InputBorder.none,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                SizedBox(
                                  height: 44,
                                  child: ElevatedButton(
                                    onPressed: _handleSubscribe,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppDesignSystem.warmGold,
                                      foregroundColor: Colors.black,
                                      elevation: 0,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 22,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                    ),
                                    child: const Text(
                                      'SUBSCRIBE',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.8,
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
            ),
          ),

          // ── 3. Multi-Column Navigation Links ──────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 40),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: WebLayout.contentMaxWidth,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Brand Column
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              AppLogo(height: 30, color: Colors.white),
                              const SizedBox(width: 8),
                              const Text(
                                'MUDAY',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 2.0,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Ethiopia’s premier cultural lifestyle marketplace. Curating timeless Habesha fashion, handcrafted leather goods, contemporary chiffon, and heirloom jewelry.',
                            style: TextStyle(
                              color: mutedColor,
                              fontSize: 12,
                              height: 1.7,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              _SocialPill(
                                label: 'Instagram',
                                icon: Icons.camera_alt_outlined,
                                onTap: () {},
                              ),
                              const SizedBox(width: 8),
                              _SocialPill(
                                label: 'Telegram',
                                icon: Icons.send_rounded,
                                onTap: () {},
                              ),
                              const SizedBox(width: 8),
                              _SocialPill(
                                label: 'TikTok',
                                icon: Icons.music_note_outlined,
                                onTap: () {},
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 48),

                    // Shop Column
                    Expanded(
                      flex: 2,
                      child: _FooterColumn(
                        title: 'Shop',
                        links: [
                          _FooterLink(
                            'Habesha Kemis',
                            () => context.push('/products/habesha-kemis'),
                          ),
                          _FooterLink(
                            'Chiffon Dresses',
                            () => context.push('/products/chiffon'),
                          ),
                          _FooterLink(
                            'Leather Crafts',
                            () => context.push('/products/leather'),
                          ),
                          _FooterLink(
                            'Traditional Jewelry',
                            () => context.push('/products/jewelry'),
                          ),
                          _FooterLink(
                            'New Arrivals',
                            () => context.push('/products/new-arrivals'),
                          ),
                          _FooterLink(
                            'Flash Sales',
                            () => context.push('/products/flash-sales'),
                          ),
                        ],
                        textColor: textColor,
                        mutedColor: mutedColor,
                      ),
                    ),

                    // Customer Care Column
                    Expanded(
                      flex: 2,
                      child: _FooterColumn(
                        title: 'Customer Care',
                        links: [
                          _FooterLink('Help & Support', () => context.push('/help')),
                          _FooterLink('Track My Order', () => context.push('/orders')),
                          _FooterLink('Size Guide', () => context.push('/size-guide')),
                          _FooterLink(
                            'Payment Methods',
                            () => context.push('/payment-methods'),
                          ),
                          _FooterLink(
                            'Seller Verification',
                            () => context.push('/seller-registration'),
                          ),
                        ],
                        textColor: textColor,
                        mutedColor: mutedColor,
                      ),
                    ),

                    // About Muday Column
                    Expanded(
                      flex: 2,
                      child: _FooterColumn(
                        title: 'About Muday',
                        links: [
                          _FooterLink(
                            'Our Heritage',
                            () => context.push('/legal/about'),
                          ),
                          _FooterLink(
                            'Artisan Partnerships',
                            () => context.push('/legal/about'),
                          ),
                          _FooterLink(
                            'Become a Seller',
                            () => context.push('/seller-registration'),
                          ),
                          _FooterLink(
                            'Terms of Service',
                            () => context.push('/legal/terms-of-service'),
                          ),
                          _FooterLink(
                            'Privacy Policy',
                            () => context.push('/legal/privacy-policy'),
                          ),
                        ],
                        textColor: textColor,
                        mutedColor: mutedColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          Divider(color: dividerColor, height: 1),

          // ── 4. Bottom Copyright & Payment Methods ──────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: WebLayout.contentMaxWidth,
                ),
                child: Row(
                  children: [
                    Text(
                      '© ${DateTime.now().year} MUDAY Cultural Fashion. All rights reserved.',
                      style: TextStyle(color: mutedColor, fontSize: 11),
                    ),
                    const Spacer(),
                    // Accepted Payment Badges
                    Row(
                      children: [
                        _PaymentPill('Telebirr'),
                        const SizedBox(width: 6),
                        _PaymentPill('CBE Birr'),
                        const SizedBox(width: 6),
                        _PaymentPill('Visa'),
                        const SizedBox(width: 6),
                        _PaymentPill('Mastercard'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureBadge extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _FeatureBadge({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: AppDesignSystem.warmGold, size: 24),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SocialPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _SocialPill({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: Colors.white70),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentPill extends StatelessWidget {
  final String text;

  const _PaymentPill(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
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
            fontSize: 12,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 14),
        ...links.map(
          (link) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: link.onTap,
              child: Text(
                link.label,
                style: TextStyle(
                  color: mutedColor,
                  fontSize: 12,
                  height: 1.4,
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
