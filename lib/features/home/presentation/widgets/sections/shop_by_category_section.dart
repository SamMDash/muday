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

    final crossAxisCount = isDesktop || !isPortrait ? 4 : (isTablet ? 3 : 2);
    final itemWidth = screenWidth / crossAxisCount;
    final itemHeight = itemWidth * 1.3;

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
              final sectionHeight = constraints.maxWidth * 0.6;

              return SizedBox(
                height: sectionHeight,
                child: isDesktop
                    ? Row(
                        children: [
                          // First image taking the left 1/3
                          Expanded(
                            flex: 1,
                            child: _buildCategoryImage(widget.categories[0], sectionHeight, constraints.maxWidth / 3),
                          ),
                          const SizedBox(width: 8.0),
                          // Remaining images taking the right 2/3
                          Expanded(
                            flex: 2,
                            child: Column(
                              children: [
                                Row(
                                  children: List.generate(3, (index) {
                                    return Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.all(4.0),
                                        child: _buildCategoryImage(widget.categories[index + 1], sectionHeight / 2, constraints.maxWidth / 3),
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
                                        child: _buildCategoryImage(widget.categories[index + 4], sectionHeight / 2, constraints.maxWidth / 3),
                                      ),
                                    );
                                  }),
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    : Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: _buildCategoryImage(widget.categories[0], 2 * sectionHeight / 3, constraints.maxWidth / 2),
                              ),
                              const SizedBox(width: 8.0),
                              Expanded(
                                flex: 2,
                                child: Column(
                                  children: List.generate(2, (index) {
                                    return Padding(
                                      padding: const EdgeInsets.all(4.0),
                                      child: _buildCategoryImage(widget.categories[index + 1], sectionHeight / 3, constraints.maxWidth / 2),
                                    );
                                  }),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8.0),
                          Row(
                            children: List.generate(4, (index) {
                              return Padding(
                                padding: const EdgeInsets.all(4.0),
                                child: _buildCategoryImage(widget.categories[index + 3], sectionHeight / 3, constraints.maxWidth / 4),
                              );
                            }),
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

  Widget _buildCategoryImage(Map<String, String> category, double height, double width) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        image: DecorationImage(
          image: NetworkImage(category['imageUrl']!),
          fit: BoxFit.cover,
        ),
        borderRadius: BorderRadius.circular(8.0),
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