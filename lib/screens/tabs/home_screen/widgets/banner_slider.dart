import 'package:flutter/material.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import 'package:go_router/go_router.dart';

class BannerSlider extends StatefulWidget {
  final List<String> bannerImages;
  
  const BannerSlider({
    super.key,
    required this.bannerImages,
  });

  @override
  State<BannerSlider> createState() => _BannerSliderState();
}

class _BannerSliderState extends State<BannerSlider> {
  int _currentBannerIndex = 0;

  Widget _buildBannerItem(String url) {
    return Stack(
      children: [
        // Shimmer loading for image
        Container(
          width: double.infinity,
          height: double.infinity,
          color: Colors.grey.shade200,
        ),
        
        // Image with shimmer loading effect
        SizedBox(
          width: double.infinity,
          height: MediaQuery.of(context).size.width > 768 ? 300 : 200,
          child: CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            placeholder: (context, url) => Shimmer.fromColors(
              baseColor: Colors.grey[300]!,
              highlightColor: Colors.grey[100]!,
              child: Container(color: Colors.white),
            ),
            errorWidget: (context, url, error) => const Icon(Icons.error),
          ),
        ),
        
        // Content overlay with gradient
        Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Colors.black.withAlpha((0.7 * 255).toInt())],
            ),
          ),
        ),
        
        // Content (text and buttons)
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.all(24),
            width: double.infinity,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getBannerTitle(_currentBannerIndex),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    shadows: [
                      Shadow(
                        color: Colors.black54,
                        offset: Offset(0, 2),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _getBannerSubtitle(_currentBannerIndex),
                  style: TextStyle(
                    color: Colors.white.withAlpha((0.9 * 255).toInt()),
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    shadows: [
                      const Shadow(
                        color: Colors.black54,
                        offset: Offset(0, 1),
                        blurRadius: 2,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    ElevatedButton(
                      onPressed: () => context.push('/products/featured'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        elevation: 4,
                      ),
                      child: const Text(
                        'Shop Now', 
                        style: TextStyle(
                          fontSize: 16, 
                          fontWeight: FontWeight.bold
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    TextButton(
                      onPressed: () => context.push('/products/new-arrivals'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                      child: const Row(
                        children: [
                          Text('View Collection', style: TextStyle(fontSize: 15)),
                          SizedBox(width: 4),
                          Icon(Icons.arrow_forward_ios, size: 12),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _getBannerTitle(int index) {
    switch (index) {
      case 0: return 'Summer Collection';
      case 1: return 'New Arrivals';
      case 2: return 'Sale Up To 70%';
      case 3: return 'Exclusive Offers';
      default: return 'Featured Collection';
    }
  }

  String _getBannerSubtitle(int index) {
    switch (index) {
      case 0: return 'Discover the latest trends for the season';
      case 1: return 'Fresh styles just for you';
      case 2: return 'Limited time discount on selected items';
      case 3: return 'Member exclusive deals this weekend only';
      default: return 'Find your perfect style';
    }
  }

  Widget _buildBannerIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: widget.bannerImages.asMap().entries.map((entry) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: _currentBannerIndex == entry.key ? 18 : 8,
          height: 8,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: _currentBannerIndex == entry.key
                ? Theme.of(context).primaryColor
                : Colors.grey.withAlpha((0.4 * 255).toInt()),
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: CarouselSlider(
            items: widget.bannerImages.map((url) => _buildBannerItem(url)).toList(),
            options: CarouselOptions(
              autoPlay: true,
              enlargeCenterPage: true,
              aspectRatio: MediaQuery.of(context).size.width > 768 ? 2.5 : 1.2,
              viewportFraction: 1.0,
              onPageChanged: (index, reason) {
                setState(() => _currentBannerIndex = index);
              },
            ),
          ),
        ),
        const SizedBox(height: 16),
        _buildBannerIndicator(),
      ],
    );
  }
}