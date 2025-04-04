import 'package:flutter/material.dart';
import 'package:zemen/widgets/product_list.dart';

class FlashSalesScreen extends StatelessWidget {
  const FlashSalesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProductListScreen(
      title: 'Flash Sales',
      productType: 'flash-sales',
    );
  }
}