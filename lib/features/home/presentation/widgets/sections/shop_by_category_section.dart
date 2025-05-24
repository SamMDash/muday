import 'package:flutter/material.dart';

class ShopByCategorySection extends StatefulWidget {
  final List<Map<String, String>> categories;

  const ShopByCategorySection({
    super.key,
    required this.categories,
  });

  @override
  State<ShopByCategorySection> createState() => _ShopByCategorySectionState();
}

class _ShopByCategorySectionState extends State<ShopByCategorySection> {
  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isPortrait = screenHeight > screenWidth;
    final isDesktop = screenWidth > 1024;
    final isTablet = screenWidth > 768 && screenWidth <= 1024;

    // Adjust heights based on orientation
    final double featuredImageHeight = isPortrait 
        ? (isDesktop ? 450 : isTablet ? 380 : 260)
        : (isDesktop ? 520 : isTablet ? 420 : 300);
    final double smallImageHeight = isPortrait
        ? (isDesktop ? 220 : isTablet ? 180 : 125)
        : (isDesktop ? 254 : isTablet ? 206 : 145);
    final double bottomImageHeight = isPortrait
        ? (isDesktop ? 220 : isTablet ? 180 : 115)
        : (isDesktop ? 254 : isTablet ? 206 : 135);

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
          const SizedBox(height: 16.0),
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
                        const SizedBox(width: 8.0),
                        // Remaining images taking the right 2/3
                        Expanded(
                          flex: 2,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: List.generate(3, (index) {
                                  return Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.all(4.0),
                                      child: _buildCategoryImage(
                                        widget.categories[index + 1], 
                                        height: smallImageHeight,
                                      ),
                                    ),
                                  );
                                }),
                              ),
                              const SizedBox(height: 8.0),
                              Row(
                                children: List.generate(3, (index) {
                                  return Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.all(4.0),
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
                              const SizedBox(width: 8.0),
                              Expanded(
                                flex: 1,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: List.generate(2, (index) {
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 8.0),
                                      child: _buildCategoryImage(
                                        widget.categories[index + 1],
                                        height: (featuredImageHeight - 8) / 2,
                                      ),
                                    );
                                  }),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8.0),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: List.generate(4, (index) {
                                return Container(
                                  margin: const EdgeInsets.only(right: 8.0),
                                  width: (maxWidth - 24) / 4,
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

  Widget _buildCategoryImage(Map<String, String> category, {required double height}) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        image: DecorationImage(
          image: NetworkImage(category['imageUrl']!),
          fit: BoxFit.cover,
        ),
      ),
      child: Align(
        alignment: Alignment.bottomLeft,
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Text(
            category['name']!,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16.0,
              shadows: [
                Shadow(
                  color: Colors.black,
                  blurRadius: 4.0,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}