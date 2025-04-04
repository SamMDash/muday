import 'package:flutter/material.dart';
import 'package:zemen/widgets/product_list.dart';

class FeaturedProductsScreen extends StatelessWidget {
  const FeaturedProductsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProductListScreen(
      title: 'Featured Products',
      productType: 'featured',
    );
  }
}