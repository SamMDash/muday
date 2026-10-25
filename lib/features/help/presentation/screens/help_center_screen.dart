import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

class HelpCenterScreen extends StatefulWidget {
  const HelpCenterScreen({super.key});

  @override
  State<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends State<HelpCenterScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  final List<Map<String, dynamic>> _helpCategories = [
    {
      'title': 'Orders & Tracking',
      'icon': Icons.local_shipping_outlined,
      'description': 'Track status, live updates, and dispatch timelines',
      'route': '/orders',
    },
    {
      'title': 'Size & Fitting Guide',
      'icon': Icons.straighten_outlined,
      'description': 'Habesha Kemis measurements, leather shoe & coat fits',
      'route': '/size-guide',
    },
    {
      'title': 'Authenticity & Craft',
      'icon': Icons.verified_outlined,
      'description': '100% Ethiopian handspun cotton, silver & artisan certification',
      'route': null,
    },
    {
      'title': 'Payments & Security',
      'icon': Icons.payment_outlined,
      'description': 'Card processing, Chapa, Telebirr & wire instructions',
      'route': '/payment-methods',
    },
    {
      'title': 'Delivery & Shipping',
      'icon': Icons.public_outlined,
      'description': 'Domestic delivery across Ethiopia & worldwide DHL Express',
      'route': null,
    },
    {
      'title': 'Artisan Partnership',
      'icon': Icons.storefront_outlined,
      'description': 'Join MUDAY as a certified heritage creator or boutique',
      'route': '/seller-registration',
    },
  ];

  final List<Map<String, String>> _faqs = [
    {
      'q': 'How do I track my handcrafted order?',
      'a': 'Every artisan shipment receives a live tracking code upon dispatch. You can track your package directly under My Account > Order History or click Track Package on your order confirmation.',
    },
    {
      'q': 'Are all Habesha Kemis authentic and hand-woven?',
      'a': 'Yes. Every Kemis and traditional attire listed on MUDAY is woven with genuine Shemane craftsmanship using hand-spun Ethiopian cotton (Shemma) and embroidered with traditional Tibeb designs.',
    },
    {
      'q': 'Can I request customized sizing or tailored lengths?',
      'a': 'Absolutely! Use our Size Guide to take your exact body measurements, and message the artisan seller directly through our built-in product chat prior to dispatch.',
    },
    {
      'q': 'What payment methods does MUDAY accept?',
      'a': 'We accept all major international Credit & Debit Cards, local bank transfers, and verified mobile payment gateways for seamless domestic and international checkout.',
    },
    {
      'q': 'What is your return & exchange policy?',
      'a': 'We offer a 14-day heritage satisfaction guarantee. If an item arrives damaged or does not match its artisan specification, we will facilitate an exchange or complete refund.',
    },
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _launchEmailConcierge() async {
    final Uri emailLaunchUri = Uri(
      scheme: 'mailto',
      path: 'support@muday.heritage',
      query: 'subject=Customer Inquiry - MUDAY Support',
    );
    try {
      await launchUrl(emailLaunchUri);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = WebLayout.isDesktopWeb(context);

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
                    AppDesignSystem.warmCream.withValues(alpha: 0.88),
                    AppDesignSystem.warmCream.withValues(alpha: 0.96),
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
                    child: Column(
                      children: [
                        WebLayout.constrain(
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: isDesktop ? 32.0 : 20.0,
                              vertical: 24.0,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Hero Header
                                Center(
                                  child: Column(
                                    children: [
                                      const SizedBox(height: 12),
                                      Text(
                                        'HOW CAN WE HELP YOU?',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: isDesktop ? 36 : 28,
                                          fontWeight: FontWeight.w900,
                                          color: AppDesignSystem.warmBrown,
                                          letterSpacing: 1.5,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Search guidance, sizing assistance, orders, or contact our heritage concierge',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: AppDesignSystem.warmBrown.withValues(alpha: 0.75),
                                        ),
                                      ),
                                      const SizedBox(height: 24),
                                      // Search Bar
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(maxWidth: 620),
                                        child: TextField(
                                          controller: _searchController,
                                          onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
                                          decoration: InputDecoration(
                                            hintText: 'Search for questions, delivery, sizes, artisan inquiries...',
                                            prefixIcon: const Icon(Icons.search, color: AppDesignSystem.warmBrown),
                                            filled: true,
                                            fillColor: Colors.white.withValues(alpha: 0.75),
                                            border: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(16),
                                              borderSide: BorderSide(
                                                color: AppDesignSystem.warmGold.withValues(alpha: 0.3),
                                              ),
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(16),
                                              borderSide: BorderSide(
                                                color: AppDesignSystem.warmGold.withValues(alpha: 0.3),
                                              ),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(16),
                                              borderSide: const BorderSide(
                                                color: AppDesignSystem.warmBrown,
                                                width: 1.5,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 48),

                                // Categories Grid
                                _sectionHeader('EXPLORE TOPICS'),
                                const SizedBox(height: 16),
                                LayoutBuilder(
                                  builder: (context, constraints) {
                                    final columns = isDesktop ? 3 : 1;
                                    if (columns == 1) {
                                      return Column(
                                        children: _helpCategories.map((c) => _buildTopicTile(c)).toList(),
                                      );
                                    }
                                    return GridView.builder(
                                      shrinkWrap: true,
                                      physics: const NeverScrollableScrollPhysics(),
                                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 3,
                                        crossAxisSpacing: 18,
                                        mainAxisSpacing: 18,
                                        childAspectRatio: 2.1,
                                      ),
                                      itemCount: _helpCategories.length,
                                      itemBuilder: (context, idx) => _buildTopicCard(_helpCategories[idx]),
                                    );
                                  },
                                ),

                                const SizedBox(height: 48),

                                // FAQs
                                _sectionHeader('FREQUENTLY ASKED QUESTIONS'),
                                const SizedBox(height: 16),
                                Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.5),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                                    ),
                                  ),
                                  child: ListView.separated(
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    itemCount: _filteredFaqs.length,
                                    separatorBuilder: (_, __) => Divider(
                                      height: 1,
                                      color: AppDesignSystem.warmGold.withValues(alpha: 0.15),
                                    ),
                                    itemBuilder: (context, index) {
                                      final faq = _filteredFaqs[index];
                                      return Theme(
                                        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                                        child: ExpansionTile(
                                          title: Text(
                                            faq['q']!,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: AppDesignSystem.warmBrown,
                                              fontSize: 15,
                                            ),
                                          ),
                                          iconColor: AppDesignSystem.warmGold,
                                          collapsedIconColor: AppDesignSystem.warmBrown,
                                          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                          children: [
                                            Text(
                                              faq['a']!,
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: AppDesignSystem.warmBrown.withValues(alpha: 0.8),
                                                height: 1.5,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                ),

                                const SizedBox(height: 48),

                                // Direct Contact Strip
                                Container(
                                  padding: const EdgeInsets.all(28),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        AppDesignSystem.warmBrown,
                                        AppDesignSystem.warmBrown.withValues(alpha: 0.9),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppDesignSystem.warmBrown.withValues(alpha: 0.2),
                                        blurRadius: 16,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.headset_mic_outlined,
                                          color: AppDesignSystem.warmGold,
                                          size: 32,
                                        ),
                                      ),
                                      const SizedBox(width: 24),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: const [
                                            Text(
                                              'Still Need Assistance?',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            SizedBox(height: 4),
                                            Text(
                                              'Our dedicated heritage support concierge is available 24/7 to assist with orders and inquiries.',
                                              style: TextStyle(color: Colors.white70, fontSize: 13),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      ElevatedButton.icon(
                                        onPressed: _launchEmailConcierge,
                                        icon: const Icon(Icons.mail_outline, size: 18, color: Colors.black87),
                                        label: const Text(
                                          'Email Concierge',
                                          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppDesignSystem.warmGold,
                                          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (isDesktop) const WebFooter(),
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

  List<Map<String, String>> get _filteredFaqs {
    if (_searchQuery.isEmpty) return _faqs;
    return _faqs.where((f) {
      return f['q']!.toLowerCase().contains(_searchQuery) || f['a']!.toLowerCase().contains(_searchQuery);
    }).toList();
  }

  Widget _sectionHeader(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w900,
        color: AppDesignSystem.warmBrown.withValues(alpha: 0.6),
        letterSpacing: 1.5,
      ),
    );
  }

  Widget _buildTopicCard(Map<String, dynamic> item) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
          ),
          child: InkWell(
            onTap: item['route'] != null ? () => context.push(item['route'] as String) : null,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.warmGold.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(item['icon'] as IconData, color: AppDesignSystem.warmBrown, size: 24),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          item['title'] as String,
                          style: TextStyle(
                            color: AppDesignSystem.warmBrown,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item['description'] as String,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppDesignSystem.warmBrown.withValues(alpha: 0.7),
                            fontSize: 12,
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
      ),
    );
  }

  Widget _buildTopicTile(Map<String, dynamic> item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.15)),
      ),
      child: ListTile(
        leading: Icon(item['icon'] as IconData, color: AppDesignSystem.warmGold),
        title: Text(
          item['title'] as String,
          style: TextStyle(color: AppDesignSystem.warmBrown, fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          item['description'] as String,
          style: TextStyle(color: AppDesignSystem.warmBrown.withValues(alpha: 0.7), fontSize: 12),
        ),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppDesignSystem.warmGold),
        onTap: item['route'] != null ? () => context.push(item['route'] as String) : null,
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
              'Help & Customer Care',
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
