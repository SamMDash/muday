import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/shared/presentation/screens/legal_document_screen.dart';

class HelpCenterScreen extends StatelessWidget {
  const HelpCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Background Pattern Layer
          Positioned.fill(
            child: Image.asset(
              'assets/images/ethiopian_pattern_bg.jpg',
              fit: BoxFit.cover,
            ),
          ),

          // Gradient Veil for readability
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppDesignSystem.warmCream.withValues(alpha: 0.85),
                    AppDesignSystem.warmCream.withValues(alpha: 0.95),
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                _buildAppBar(context),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'HOW CAN WE\nHELP YOU?',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                            color: AppDesignSystem.warmBrown,
                            height: 1.1,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            const Icon(Icons.location_on_outlined, size: 20, color: AppDesignSystem.warmGold),
                            const SizedBox(width: 12),
                            Text(
                              'Get help with a recent order',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: AppDesignSystem.warmBrown,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 40),
                        _sectionHeader('SHORTCUTS'),
                        const SizedBox(height: 16),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: const [
                              _ShortcutCard(title: 'Returns & Refunds', icon: Icons.assignment_return_outlined),
                              SizedBox(width: 16),
                              _ShortcutCard(title: 'Payments', icon: Icons.payment_outlined),
                              SizedBox(width: 16),
                              _ShortcutCard(title: 'Check Gift Card', icon: Icons.card_giftcard_outlined),
                            ],
                          ),
                        ),
                        const SizedBox(height: 40),
                        _sectionHeader('FAQS'),
                        const SizedBox(height: 12),
                        const _FAQItem(title: 'Returns & Refunds', articles: 5),
                        const _FAQItem(title: 'Order Tracking', articles: 3),
                        const _FAQItem(title: 'Payments & Pricing', articles: 6),
                        const SizedBox(height: 40),
                        _sectionHeader('LEGAL'),
                        const SizedBox(height: 12),
                        _buildAccountTile(
                          context,
                          title: 'Privacy Policy',
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => const LegalDocumentScreen(assetPath: 'assets/legal/privacy_policy.md', title: 'Privacy Policy'))),
                        ),
                        const SizedBox(height: 12),
                        _buildAccountTile(
                          context,
                          title: 'About',
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => const LegalDocumentScreen(assetPath: 'assets/legal/about.md', title: 'About'))),
                        ),
                        const SizedBox(height: 12),
                        _buildAccountTile(
                          context,
                          title: 'Terms of Service',
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => const LegalDocumentScreen(assetPath: 'assets/legal/terms_of_service.md', title: 'Terms of Service'))),
                        ),
                        const SizedBox(height: 40),
                        _sectionHeader('ACCOUNT'),
                        const SizedBox(height: 12),
                        _buildAccountTile(
                          context,
                          title: 'I want to edit my info',
                          onTap: () => context.push('/my-info'),
                        ),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w900,
          color: AppDesignSystem.warmBrown.withValues(alpha: 0.5),
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildAccountTile(BuildContext context, {required String title, required VoidCallback onTap}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.1)),
          ),
          child: ListTile(
            title: Text(
              title,
              style: TextStyle(
                color: AppDesignSystem.warmBrown,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
            trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppDesignSystem.warmGold),
            onTap: onTap,
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.4),
            border: Border(
              bottom: BorderSide(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppDesignSystem.warmBrown, size: 20),
            ),
            title: Text(
              'Help Center',
              style: AppDesignSystem.titleMedium.copyWith(
                color: AppDesignSystem.warmBrown,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ShortcutCard extends StatelessWidget {
  final String title;
  final IconData icon;

  const _ShortcutCard({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: Container(
          width: 160,
          padding: const EdgeInsets.all(20.0),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.1)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: AppDesignSystem.warmGold, size: 28),
              const SizedBox(height: 16),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14, 
                  fontWeight: FontWeight.w900, 
                  color: AppDesignSystem.warmBrown,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              const Icon(Icons.arrow_forward_rounded, size: 16, color: AppDesignSystem.warmGold),
            ],
          ),
        ),
      ),
    );
  }
}

class _FAQItem extends StatelessWidget {
  final String title;
  final int articles;

  const _FAQItem({required this.title, required this.articles});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppDesignSystem.warmGold.withValues(alpha: 0.1))),
      ),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(
          title,
          style: TextStyle(
            color: AppDesignSystem.warmBrown,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            '$articles Articles',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w900,
              color: AppDesignSystem.warmGold,
            ),
          ),
        ),
      ),
    );
  }
}
