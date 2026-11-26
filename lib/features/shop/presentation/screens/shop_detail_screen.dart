import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/services/navigation_service.dart';
import '../../../../shared/models/navigation_model.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';
import 'product_grid_screen.dart';

class CatalogDetailScreen extends ConsumerStatefulWidget {
  final String brand;
  final String category;

  const CatalogDetailScreen({
    super.key,
    required this.brand,
    required this.category,
  });

  @override
  ConsumerState<CatalogDetailScreen> createState() =>
      _CatalogDetailScreenState();
}

class _CatalogDetailScreenState extends ConsumerState<CatalogDetailScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(widget.category),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          // ── Ethiopian pattern background ──────────────────────────────────
          Positioned.fill(
            child: Image.asset(
              'assets/images/ethiopian_pattern_bg.jpg',
              fit: BoxFit.cover,
              color: Colors.white.withValues(alpha: 0.85),
              colorBlendMode: BlendMode.lighten,
            ),
          ),

          // ── Main Content ──────────────────────────────────────────────────
          SafeArea(
            child: FutureBuilder<List<CatalogItem>>(
              future: NavigationService.getTertiaryCategories(
                widget.brand,
                widget.category,
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error, size: 64, color: Colors.red),
                        const SizedBox(height: 16),
                        Text('Error loading subcategories: ${snapshot.error}'),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => setState(() {}), // Trigger rebuild
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }

                final subcategories = snapshot.data ?? [];

                return subcategories.isEmpty
                    ? _buildNoSubcategoriesMessage()
                    : _buildSubcategoryList(subcategories);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoSubcategoriesMessage() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.category_outlined, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No subcategories available for ${widget.category}',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: Colors.grey[600]),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Go Back'),
          ),
        ],
      ),
    );
  }

  Widget _buildSubcategoryList(List<CatalogItem> subcategories) {
    final isDesktop = WebLayout.isDesktopWeb(context);
    return SingleChildScrollView(
      child: Column(
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isDesktop ? 32 : 16,
                  vertical: 20,
                ),
                child: ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: subcategories.length,
                  itemBuilder: (context, index) {
                    final subcategory = subcategories[index];
                    return _buildListItem(subcategory.name);
                  },
                ),
              ),
            ),
          ),
          if (isDesktop) ...[
            const SizedBox(height: 60),
            const WebFooter(),
          ],
        ],
      ),
    );
  }

  Widget _buildListItem(String itemName) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppDesignSystem.border.withValues(alpha: 0.4),
        ),
      ),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder:
                  (context) => ProductGridScreen(
                    brand: widget.brand,
                    category: widget.category,
                    subcategory: itemName,
                  ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  itemName,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppDesignSystem.heading,
                  ),
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: AppDesignSystem.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
