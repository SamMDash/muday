import 'package:flutter/material.dart';
import 'package:zemen/widgets/product_list.dart';

class RecommendedProductsScreen extends StatelessWidget {
  const RecommendedProductsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProductListScreen(
      title: 'Recommended Products',
      productType: 'recommended',
    );
  }
}