import 'package:flutter/material.dart';
// For SystemMouseCursors

class ShopByCatalogSection extends StatefulWidget {
  final List<Map<String, String>> categories;
  final Function(String categoryName, String imageUrl)? onCategoryTap;

  const ShopByCatalogSection({
    super.key,
    required this.categories,
    this.onCategoryTap,
  });

  @override
  State<ShopByCatalogSection> createState() => _ShopByCatalogSectionState();
}

class _ShopByCatalogSectionState extends State<ShopByCatalogSection> {
  // Define a constant for standardized spacing
  final double standardSpacing = 8.0;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isPortrait = screenHeight > screenWidth;
    final isDesktop = screenWidth > 1024;
    final isTablet =
        screenWidth > 768 &&
        screenWidth <= 1024; // Adjust heights based on orientation
    // Base height values
    final double baseHeightFeatured = isPortrait
        ? (isDesktop
              ? 450
              : isTablet
              ? 380
              : 260)
        : (isDesktop
              ? 520
              : isTablet
              ? 420
              : 300);
    final double baseSmallHeight = isPortrait
        ? (isDesktop
              ? 220
              : isTablet
              ? 180
              : 125)
        : (isDesktop
              ? 254
              : isTablet
              ? 206
              : 145);
    final double baseBottomHeight = isPortrait
        ? (isDesktop
              ? 220
              : isTablet
              ? 180
              : 115)
        : (isDesktop
              ? 254
              : isTablet
              ? 206
              : 135);
    // Calculate adjusted heights to ensure perfect alignment

    // For the desktop layout, ensure featured image height equals 2 small images + spacing between them
    final double smallImageHeight = baseSmallHeight;
    final double featuredImageHeight = isDesktop
        ? (smallImageHeight * 2) +
              (standardSpacing) // Two small images plus spacing
        : baseHeightFeatured;

    // For the mobile/tablet layout
    final double rightColumnItemHeight =
        (featuredImageHeight - standardSpacing) / 2;

    // Bottom row height
    final double bottomImageHeight = baseBottomHeight;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Shop By Category",
            style: TextStyle(
              fontSize: isDesktop ? 32.0 : 22.0,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: standardSpacing),
          LayoutBuilder(
            builder: (context, constraints) {
              final maxWidth = constraints.maxWidth;

              return isDesktop
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // First image taking the left 1/3
                        Expanded(
                          flex: 1,
                          child: _buildCategoryImage(
                            widget.categories[0],
                            height: featuredImageHeight,
                          ),
                        ),
                        SizedBox(
                          width: standardSpacing,
                        ), // Remaining images taking the right 2/3
                        Expanded(
                          flex: 2,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: List.generate(3, (index) {
                                  final isFirst = index == 0;
                                  final isLast = index == 2;
                                  return Expanded(
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        left: isFirst ? 0 : standardSpacing / 2,
                                        right: isLast ? 0 : standardSpacing / 2,
                                      ),
                                      child: _buildCategoryImage(
                                        widget.categories[index + 1],
                                        height: smallImageHeight,
                                      ),
                                    ),
                                  );
                                }),
                              ),
                              SizedBox(height: standardSpacing),
                              Row(
                                children: List.generate(3, (index) {
                                  final isFirst = index == 0;
                                  final isLast = index == 2;
                                  return Expanded(
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        left: isFirst ? 0 : standardSpacing / 2,
                                        right: isLast ? 0 : standardSpacing / 2,
                                      ),
                                      child: _buildCategoryImage(
                                        widget.categories[index + 4],
                                        height: smallImageHeight,
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 1,
                                child: _buildCategoryImage(
                                  widget.categories[0],
                                  height: featuredImageHeight,
                                ),
                              ),
                              SizedBox(width: standardSpacing),
                              Expanded(
                                flex: 1,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: List.generate(2, (index) {
                                    final isFirst = index == 0;
                                    return Padding(
                                      padding: EdgeInsets.only(
                                        bottom: isFirst ? standardSpacing : 0,
                                      ),
                                      child: _buildCategoryImage(
                                        widget.categories[index + 1],
                                        height: rightColumnItemHeight,
                                      ),
                                    );
                                  }),
                                ),
                              ),
                            ],
                          ),
                          // Consistent spacing for small screens
                          SizedBox(height: standardSpacing),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: List.generate(4, (index) {
                                final isLast = index == 3;
                                return Container(
                                  margin: EdgeInsets.only(
                                    right: isLast ? 0 : standardSpacing,
                                  ),
                                  width: (maxWidth - (3 * standardSpacing)) / 4,
                                  child: _buildCategoryImage(
                                    widget.categories[index + 3],
                                    height: bottomImageHeight,
                                  ),
                                );
                              }),
                            ),
                          ),
                        ],
                      ),
                    );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryImage(
    Map<String, String> category, {
    required double height,
  }) {
    // Use the height directly as we've already calculated it properly
    final adjustedHeight = height;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () {
          if (widget.onCategoryTap != null) {
            widget.onCategoryTap!(category['name']!, category['imageUrl']!);
          }
        },
        child: Container(
          height: adjustedHeight,
          decoration: BoxDecoration(
            image: DecorationImage(
              image: NetworkImage(category['imageUrl']!),
              fit: BoxFit.cover,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(25),
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Gradient overlay for better text visibility
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withAlpha((0.6 * 255).toInt()),
                    ],
                    stops: const [0.6, 1.0],
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Text(
                    category['name']!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16.0,
                      shadows: [Shadow(color: Colors.black, blurRadius: 4.0)],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
