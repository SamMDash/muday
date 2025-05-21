import 'package:flutter/material.dart';
import 'package:zemen/features/products/presentation/widgets/product_list.dart';

class TrendingProductsScreen extends StatelessWidget {
  const TrendingProductsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProductListScreen(
      title: 'Trending Products',
      productType: 'trending',
    );
  }
}