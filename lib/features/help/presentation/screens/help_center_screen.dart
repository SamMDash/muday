import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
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
      'description': 'Review the latest order status and available order details',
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
      'description': 'Review materials, techniques and provenance stated in each listing',
      'route': null,
    },
    {
      'title': 'Payments & Security',
      'icon': Icons.payment_outlined,
      'description': 'See the payment methods offered for your checkout',
      'route': '/payment-methods',
    },
    {
      'title': 'Delivery & Shipping',
      'icon': Icons.public_outlined,
      'description': 'Review delivery availability and charges during checkout',
      'route': null,
    },
    {
      'title': 'Artisan Partnership',
      'icon': Icons.storefront_outlined,
      'description': 'Information for sellers interested in joining MUDAY',
      'route': '/seller-registration',
    },
  ];

  final List<Map<String, String>> _faqs = [
    {
      'q': 'Where can I check my order status?',
      'a': 'Open Orders from your account to review the latest status and details recorded for each order. A carrier tracking reference is shown only when one is available for that order.',
    },
    {
      'q': 'How can I learn about an item’s materials and craftsmanship?',
      'a': 'Review the individual product description and seller information. Materials, construction methods and origin can vary between listings.',
    },
    {
      'q': 'Can I request a different size or custom measurements?',
      'a': 'Check the product listing and size guide first. If the listing provides a seller contact option, confirm sizing and customization details before placing your order.',
    },
    {
      'q': 'Which payment methods are available?',
      'a': 'The payment options shown during checkout are the options currently available for that order. Availability can vary by checkout channel.',
    },
    {
      'q': 'How do returns and exchanges work?',
      'a': 'Review the current Terms of Service and any product-specific conditions before ordering. If an order has an issue, start with the order details in your account.',
    },
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = WebLayout.isDesktopWeb(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          Positioned.fill(
            child: ColoredBox(color: AppDesignSystem.background),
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
                                        'HOW CAN WE HELP?',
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
                                        'Find guidance about products, sizing, orders and checkout.',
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
                                            prefixIcon: Icon(Icons.search, color: AppDesignSystem.warmBrown),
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
                                              borderSide: BorderSide(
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

                                Container(
                                  padding: const EdgeInsets.all(24),
                                  decoration: BoxDecoration(
                                    color: AppDesignSystem.surface,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(color: AppDesignSystem.border),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(Icons.receipt_long_outlined, color: AppDesignSystem.accent, size: 30),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text('Need help with an order?', style: AppDesignSystem.titleMedium.copyWith(color: AppDesignSystem.heading)),
                                            const SizedBox(height: 4),
                                            Text('Open your orders to review the latest status and information available for each purchase.', style: AppDesignSystem.bodySmall.copyWith(color: AppDesignSystem.onSurfaceSecondary)),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      OutlinedButton(
                                        onPressed: () => context.push('/orders'),
                                        child: const Text('View orders'),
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
        trailing: Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppDesignSystem.warmGold),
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
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppDesignSystem.warmBrown, size: 20),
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
