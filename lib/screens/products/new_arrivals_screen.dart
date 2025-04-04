import 'package:flutter/material.dart';
import 'package:zemen/widgets/product_list.dart';

class NewArrivalsScreen extends StatelessWidget {
  const NewArrivalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProductListScreen(
      title: 'New Arrivals',
      productType: 'new-arrivals',
    );
  }
}