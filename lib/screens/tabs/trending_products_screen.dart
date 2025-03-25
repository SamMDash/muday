import 'package:flutter/material.dart';
import 'package:zemen/widgets/product_list.dart';
import 'package:zemen/widgets/product_card.dart';
import 'package:zemen/providers/product_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TrendingProductsScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const ProductListScreen(
      title: 'Trending Products',
      productType: 'trending',
    );
  }
}