import 'dart:ui';
import 'package:flutter/material.dart';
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

  final List<Map<String, String>> _faqs = [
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
                              horizontal: AppDesignSystem.getResponsivePadding(context).left,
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
                                          color: AppDesignSystem.heading,
                                          letterSpacing: 1.5,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Find guidance about products, sizing, orders and checkout.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: AppDesignSystem.heading.withValues(alpha: 0.75),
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
                                            prefixIcon: Icon(Icons.search, color: AppDesignSystem.heading),
                                            filled: true,
                                            fillColor: AppDesignSystem.surface,
                                            border: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(16),
                                              borderSide: BorderSide(
                                                color: AppDesignSystem.primary.withValues(alpha: 0.3),
                                              ),
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(16),
                                              borderSide: BorderSide(
                                                color: AppDesignSystem.primary.withValues(alpha: 0.3),
                                              ),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(16),
                                              borderSide: BorderSide(
                                                color: AppDesignSystem.heading,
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

                                // FAQs
                                _sectionHeader('FREQUENTLY ASKED QUESTIONS'),
                                const SizedBox(height: 16),
                                Container(
                                  decoration: BoxDecoration(
                                    color: AppDesignSystem.surface,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: AppDesignSystem.primary.withValues(alpha: 0.2),
                                    ),
                                  ),
                                  child: ListView.separated(
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    itemCount: _filteredFaqs.length,
                                    separatorBuilder: (_, __) => Divider(
                                      height: 1,
                                      color: AppDesignSystem.primary.withValues(alpha: 0.15),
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
                                              color: AppDesignSystem.heading,
                                              fontSize: 15,
                                            ),
                                          ),
                                          iconColor: AppDesignSystem.primary,
                                          collapsedIconColor: AppDesignSystem.heading,
                                          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                          children: [
                                            Text(
                                              faq['a']!,
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: AppDesignSystem.heading.withValues(alpha: 0.8),
                                                height: 1.5,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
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
        color: AppDesignSystem.heading.withValues(alpha: 0.6),
        letterSpacing: 1.5,
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          decoration: BoxDecoration(
            color: AppDesignSystem.surface,
            border: Border(
              bottom: BorderSide(
                color: AppDesignSystem.primary.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppDesignSystem.heading, size: 20),
            ),
            title: Text(
              'Help & Customer Care',
              style: AppDesignSystem.titleMedium.copyWith(
                color: AppDesignSystem.heading,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
