import 'package:flutter/material.dart';
// For SystemMouseCursors

class TrendReport extends StatelessWidget {
  final List<Map<String, String>> trends;
  final Function(String title, String category, String imageUrl)? onTrendTap;

  const TrendReport({
    super.key, 
    required this.trends, 
    this.onTrendTap,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isPortrait = screenHeight > screenWidth;
    final isDesktop = screenWidth > 1024;
    final isTablet = screenWidth > 768 && screenWidth <= 1024;    final crossAxisCount = isDesktop || !isPortrait ? 4 : (isTablet ? 3 : 2);
    final itemWidth = screenWidth / crossAxisCount; // Use full width
    final itemHeight = itemWidth * 1.4; // Adjust height proportionally

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,            children: [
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
              Padding(
                padding: const EdgeInsets.only(left: 16.0),
                child: Text(
                  "What's Hot Right Now",
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                    color: Colors.black,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.only(left: 16.0),
                child: Container(
                  height: 4,
                  width: 60,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),        GridView.builder(
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            childAspectRatio: itemWidth / itemHeight,
            mainAxisSpacing: 4.0, // Add spacing between rows
            crossAxisSpacing: 8.0, // Add spacing between columns
          ),
          itemCount: trends.length,
          itemBuilder: (context, index) {
            return _buildTrendItem(
              context,
              trends[index]['title'] ?? '',
              trends[index]['imagePath'] ?? '',
              itemWidth,
              itemHeight,
            );
          },
        ),
      ],
    );
  }
  Widget _buildTrendItem(BuildContext context, String title, String imagePath, double width, double height) {
    // Calculate a slightly smaller image height to leave room for the text
    final imageHeight = height * 0.85;
    
    // Get the category from the trend data
    final category = trends.firstWhere(
      (trend) => trend['title'] == title,
      orElse: () => {'category': ''},
    )['category'] ?? '';
      return GestureDetector(
      onTap: () {
        if (onTrendTap != null) {
          onTrendTap!(title, category, imagePath);
        }
      },
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Column(
          mainAxisSize: MainAxisSize.min, // Use minimal space in main axis
          crossAxisAlignment: CrossAxisAlignment.stretch, // Stretch contents horizontally
          children: [
            Stack(
              children: [
                Container(
                  width: width,
                  height: imageHeight, // Use adjusted height for the image
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 8,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    child: Image.network(
                      imagePath,
                      width: width,
                      height: imageHeight,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: Colors.grey[200],
                          child: Icon(Icons.broken_image, color: Colors.grey[500], size: 40),
                        );
                      },
                    ),
                  ),                ),
                Positioned(
                  bottom: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
            Container(
              width: width,
              padding: const EdgeInsets.symmetric(vertical: 4), // Reduced padding
              child: Text(
                title.toUpperCase(),
                style: TextStyle(
                  fontSize: 14, // Slightly reduced font size
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                  letterSpacing: 1.0,
                ),
                textAlign: TextAlign.center,
                maxLines: 1, // Limit to one line
                overflow: TextOverflow.ellipsis, // Handle overflow text
              ),
            ),
          ],
        ),
      ),
    );
  }
}