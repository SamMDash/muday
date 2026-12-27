import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/design/muday_glass_surface.dart';
import 'package:zemen/core/design/muday_brand_tokens.dart';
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
                                        child: MudayGlassSurface(
                                          borderRadius: 16,
                                          blur: 16,
                                          tintColor: Theme.of(context).brightness == Brightness.dark
                                              ? MudayBrandTokens.champagne
                                              : MudayBrandTokens.antiqueGold,
                                          tintOpacity: Theme.of(context).brightness == Brightness.dark
                                              ? 0.16
                                              : 0.13,
                                          borderColor: Theme.of(context).brightness == Brightness.dark
                                              ? MudayBrandTokens.champagne
                                              : MudayBrandTokens.bronze,
                                          borderOpacity: 0.24,
                                          shadow: false,
                                          child: TextField(
                                            controller: _searchController,
                                            onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
                                            style: TextStyle(color: AppDesignSystem.heading),
                                            cursorColor: AppDesignSystem.primary,
                                            decoration: InputDecoration(
                                              hintText: 'Search for questions, delivery, sizes, artisan inquiries...',
                                              hintStyle: TextStyle(
                                                color: AppDesignSystem.heading.withValues(alpha: 0.58),
                                              ),
                                              prefixIcon: Icon(Icons.search, color: AppDesignSystem.heading),
                                              border: InputBorder.none,
                                              enabledBorder: InputBorder.none,
                                              focusedBorder: InputBorder.none,
                                              contentPadding: const EdgeInsets.symmetric(
                                                horizontal: 16,
                                                vertical: 17,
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
                                MudayGlassSurface(
                                  borderRadius: 18,
                                  blur: 16,
                                  tintColor: Theme.of(context).brightness == Brightness.dark
                                      ? MudayBrandTokens.champagne
                                      : MudayBrandTokens.antiqueGold,
                                  tintOpacity: Theme.of(context).brightness == Brightness.dark
                                      ? 0.14
                                      : 0.12,
                                  borderColor: Theme.of(context).brightness == Brightness.dark
                                      ? MudayBrandTokens.champagne
                                      : MudayBrandTokens.bronze,
                                  borderOpacity: 0.22,
                                  shadow: false,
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
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      leading: IconButton(
        onPressed: () => Navigator.of(context).pop(),
        icon: Icon(
          Icons.arrow_back_ios_new_rounded,
          color: AppDesignSystem.primary,
          size: 20,
        ),
      ),
      title: Text(
        'Help & Customer Care',
        style: AppDesignSystem.titleMedium.copyWith(
          color: AppDesignSystem.primary,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
