import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import 'package:zemen/constants/theme.dart';
import 'package:zemen/widgets/product_card.dart';
import 'package:zemen/providers/product_provider.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:zemen/widgets/header_widget.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/widgets/section_header.dart';
import 'package:zemen/screens/shared/product_detail_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final List<String> _bannerImages = [
    'https://images.unsplash.com/photo-1567401893414-76b7b1e5a7a5?ixlib=rb-1.2.1&auto=format&fit=crop&w=2100&q=80',
    'https://images.unsplash.com/photo-1483985988355-763728e1935b?ixlib=rb-1.2.1&auto=format&fit=crop&w=2100&q=80',
    'https://images.unsplash.com/photo-1490481651871-ab68de25d43d?ixlib=rb-1.2.1&auto=format&fit=crop&w=2100&q=80',
  ];

  String _selectedCategory = 'Women';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(productProvider.notifier).fetchProducts();
    });
  }

  Widget _buildProductList(productState) {
    if (productState.isLoading) {
      return const Center(child: CircularProgressIndicator());
    } else if (productState.error != null) {
      return Center(child: Text('Error: ${productState.error}'));
    } else if (productState.products.isEmpty) {
      return const Center(child: Text('No products available'));
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: productState.products.map<Widget>((product) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: ProductCard(
              id: product.id,
              name: product.name,
              description: product.description,
              price: product.price,
              imageUrl: product.images.isNotEmpty ? product.images[0] : '',
              category: product.category,
              color: product.color,
              images: product.images,
              brand: product.brand,
              countInStock: product.countInStock,
              numReviews: product.numReviews,
              rating: product.rating,
              material: product.material,
              onPress: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ProductDetailScreen(productId: product.id),
                  ),
                );
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = ref.watch(themeProvider);
    final productState = ref.watch(productProvider);

    return Scaffold(
      backgroundColor: isDarkMode ? darkBackgroundColor : backgroundColor,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(100),
        child: HeaderWidget(
          onSearchFocus: (isFocused) {
            if (isFocused) {
              Navigator.pushNamed(context, '/search');
            }
          },
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.read(productProvider.notifier).fetchProducts();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionHeader(context, 'Featured Products', isDarkMode, 'featured'),
              _buildProductList(productState),
              const SizedBox(height: 20),

              _buildSectionHeader(context, 'Recommended for You', isDarkMode, 'recommended'),
              _buildProductList(productState),
              const SizedBox(height: 20),

              _buildSectionHeader(context, 'Trending Now', isDarkMode, 'trending'),
              _buildProductList(productState),
              const SizedBox(height: 20),

              _buildSectionHeader(context, 'New Arrivals', isDarkMode, 'new-arrivals'),
              _buildProductList(productState),
              const SizedBox(height: 20),

              _buildSectionHeader(context, 'Flash Sales', isDarkMode, 'flash-sales'),
              _buildProductList(productState),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title, bool isDarkMode, String type) {
    return SectionHeader(
      title: title,
      isDarkMode: isDarkMode,
      route: '/products/$type',
    );
  }
}