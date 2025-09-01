import 'package:flutter/material.dart';
import 'package:zemen/shared/services/logger_service.dart';

/// ShopByBrandSection displays a grid of brands for navigation.
/// Uses LoggerService for error handling.
class ShopByBrandSection extends StatelessWidget {
  final List<Map<String, String>> brands;

  const ShopByBrandSection({
    super.key,
    required this.brands,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isPortrait = screenHeight > screenWidth;
    final isDesktop = screenWidth > 1024;
    final isTablet = screenWidth > 768 && screenWidth <= 1024;
    final isMobile = screenWidth <= 768;

    // Determine grid layout based on screen size
    final crossAxisCount = isDesktop || !isPortrait ? 6 : (isTablet ? 6 : 3);
    final itemWidth = screenWidth / crossAxisCount;
    final itemHeight = itemWidth * 1.5;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 16.0 : 24.0,
        vertical: isMobile ? 8.0 : 12.0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "SHOP BY BRAND",
            style: TextStyle(
              fontSize: isMobile ? 18.0 : 24.0,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16.0),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: 8.0,
              mainAxisSpacing: 8.0,
              childAspectRatio: itemWidth / itemHeight,
            ),
            itemCount: brands.length,
            itemBuilder: (context, index) {
              final brand = brands[index];
              return GestureDetector(
                onTap: () {
                  try {
                    Navigator.pushNamed(context, '/brand/${brand['name']}');
                  } catch (e, stack) {
                    LoggerService.logError('ShopByBrandSection: Error navigating to brand', error: e, stackTrace: stack);
                  }
                },
                child: Container(
                  decoration: BoxDecoration(
                    image: DecorationImage(
                      image: NetworkImage(brand['imageUrl']!),
                      fit: BoxFit.cover,
                    ),
                  ),
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    padding: const EdgeInsets.all(8.0),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                    ),
                    child: Text(
                      brand['name']!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}