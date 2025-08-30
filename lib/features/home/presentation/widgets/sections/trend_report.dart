import 'package:flutter/material.dart';
// For SystemMouseCursors

class TrendReport extends StatelessWidget {
  final List<Map<String, String>> trends;
  final Function(String title, String category, String imageUrl)? onTrendTap;

  const TrendReport({super.key, required this.trends, this.onTrendTap});
  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isPortrait = screenHeight > screenWidth;
    final isDesktop = screenWidth > 1024;
    final isTablet = screenWidth > 768 && screenWidth <= 1024;
    final crossAxisCount = isDesktop || !isPortrait ? 4 : (isTablet ? 3 : 2);
    final itemWidth = screenWidth / crossAxisCount; // Use full width
    final itemHeight = itemWidth * 1.4; // Adjust height proportionally

    return Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 16.0),
                  child: Text(
                    "THE TREND REPORT",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                      color: Colors.grey[700],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
          GridView.builder(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              childAspectRatio: itemWidth / itemHeight,
              mainAxisSpacing:
                  0.0, // Remove grid spacing, handle with containers
              crossAxisSpacing:
                  0.0, // Remove grid spacing, handle with containers
            ),
            itemCount: trends.length,
            itemBuilder: (context, index) {
              return Container(
                margin: EdgeInsets.all(
                  4.0,
                ), // Control spacing through container margins
                color: Colors.white,
                child: _buildTrendItem(
                  context,
                  trends[index]['title'] ?? '',
                  trends[index]['imagePath'] ?? '',
                  itemWidth,
                  itemHeight,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTrendItem(
    BuildContext context,
    String title,
    String imagePath,
    double width,
    double height,
  ) {
    // Get the category from the trend data
    final category =
        trends.firstWhere(
          (trend) => trend['title'] == title,
          orElse: () => {'category': ''},
        )['category'] ??
        '';

    return GestureDetector(
      onTap: () {
        if (onTrendTap != null) {
          onTrendTap!(title, category, imagePath);
        }
      },
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          decoration: BoxDecoration(color: Colors.white),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                // Use Expanded to prevent overflow
                child: Stack(
                  children: [
                    SizedBox(
                      width: width,
                      height: double.infinity,
                      child: ClipRRect(
                        child: Image.network(
                          imagePath,
                          width: width,
                          height: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              width: width,
                              height: double.infinity,
                              color: Colors.white,
                              child: Icon(
                                Icons.broken_image,
                                color: Colors.grey[500],
                                size: 40,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          "NEW",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: width,
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                child: Text(
                  title.toUpperCase(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                    letterSpacing: 0.5,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
