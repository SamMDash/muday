import 'package:flutter/material.dart';

class PromotionBanner extends StatelessWidget {
  final String title;
  final String subtitle;
  final String buttonText;
  final String routePath;

  const PromotionBanner({
    super.key,
    required this.title,
    required this.subtitle,
    required this.buttonText,
    required this.routePath,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 1024;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20.0),
      child: Container(
        width: double.infinity,
        height: isMobile ? 150 : (isTablet ? 200 : 300),
        decoration: BoxDecoration(
          image: DecorationImage(
            image: NetworkImage('https://images.pexels.com/photos/2325447/pexels-photo-2325447.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1'),
            fit: BoxFit.cover,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: isMobile ? 18 : (isTablet ? 22 : 28),
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: isMobile ? 14 : (isTablet ? 18 : 22),
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                // Navigate to shop now page
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              child: Text(
                buttonText,
                style: TextStyle(
                  fontSize: isMobile ? 12 : (isTablet ? 14 : 16),
                  color: Colors.black,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'PRICES AS MARKED | T&C’S APPLY',
              style: TextStyle(
                fontSize: isMobile ? 10 : (isTablet ? 12 : 14),
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}