import 'package:flutter/material.dart';

class SubcategoryTabs extends StatelessWidget {
  final List<String> subCategories;
  final TabController tabController;

  const SubcategoryTabs({
    super.key,
    required this.subCategories,
    required this.tabController,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(13), // 0.05 * 255 ≈ 13
            offset: const Offset(0, 2),
            blurRadius: 8,
          ),
        ],
      ),
      height: 48,
      child: TabBar(
        controller: tabController,
        isScrollable: true,
        labelColor: Theme.of(context).primaryColor,
        unselectedLabelColor: Colors.grey,
        indicatorColor: Theme.of(context).primaryColor,
        indicatorWeight: 3,
        indicatorSize: TabBarIndicatorSize.label,
        labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        unselectedLabelStyle: const TextStyle(fontSize: 14),
        tabs: subCategories.map((category) => Tab(text: category)).toList(),
      ),
    );
  }
}