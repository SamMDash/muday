import 'package:flutter/material.dart';

class SecondaryBanner extends StatelessWidget {
  const SecondaryBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Using Container with color instead of network image
        Container(
          width: double.infinity,
          height: 200,
          color: Colors.blueGrey.withAlpha(51), // 0.2 * 255 = 51
          child: const Center(
            child: Icon(
              Icons.beach_access_outlined,
              size: 64,
              color: Colors.black26,
            ),
          ),
        ),
        Container(
          width: double.infinity,
          height: 200,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.black.withAlpha(128), Colors.transparent], // 0.5 * 255 = 128
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
            ),
          ),
        ),
        Positioned(
          bottom: 20,
          left: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'SUMMER COLLECTION',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'SHOP NOW',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}