import 'package:flutter/material.dart';

class TrendReport extends StatelessWidget {
  final List<Map<String, String>> trends;

  const TrendReport({Key? key, required this.trends}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final cardWidth = screenWidth * 0.3; // Adjust card width based on screen size
    final cardHeight = cardWidth * 1.33; // Maintain aspect ratio

    try {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Text(
              "The Trend Report",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: trends.map((trend) {
                return _buildTrendCard(context, trend['title'] ?? '', trend['imagePath'] ?? '', cardWidth, cardHeight);
              }).toList(),
            ),
          ),
        ],
      );
    } catch (e, stackTrace) {
      debugPrint('Error in TrendReport: $e');
      debugPrint('StackTrace: $stackTrace');
      return Center(
        child: Text(
          'An error occurred while loading the Trend Report.',
          style: TextStyle(color: Colors.red),
        ),
      );
    }
  }

  Widget _buildTrendCard(BuildContext context, String title, String imagePath, double width, double height) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8.0),
            child: Image.network(
              imagePath,
              width: width,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                debugPrint('Error loading image: $error');
                return Container(
                  width: width,
                  height: height,
                  color: Colors.grey,
                  child: Icon(Icons.error, color: Colors.red),
                );
              },
            ),
          ),
          const SizedBox(height: 8.0),
          Text(
            title,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}