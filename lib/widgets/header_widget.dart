import 'package:flutter/material.dart';
import 'section_bar.dart';

// Updated the HeaderWidget to use SectionBar for categories.
class HeaderWidget extends StatelessWidget {
  final Function(bool) onSearchFocus;

  const HeaderWidget({
    required this.onSearchFocus,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isSmallScreen = MediaQuery.of(context).size.width < 768;

    return SingleChildScrollView( // Wrap the Column in SingleChildScrollView to prevent overflow
      child: Column(
        mainAxisSize: MainAxisSize.min, // Fixes the overflow issue by limiting the size
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
            ),
            child: isSmallScreen
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Zemen',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: Icon(Icons.search),
                            onPressed: () => onSearchFocus(true),
                          ),
                          IconButton(
                            icon: Icon(Icons.person_outline),
                            onPressed: () {},
                          ),
                          IconButton(
                            icon: Icon(Icons.favorite_border),
                            onPressed: () {},
                          ),
                          IconButton(
                            icon: Icon(Icons.shopping_bag),
                            onPressed: () {},
                          ),
                          IconButton(
                            icon: Icon(Icons.menu),
                            onPressed: () {},
                          ),
                        ],
                      ),
                    ],
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SectionBar(
                        categories: ['WOMEN', 'CURVE', 'MEN', 'KIDS', 'BEAUTY'],
                        selectedCategory: 'WOMEN',
                        onCategorySelected: (category) {},
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 15.0),
                          child: TextField(
                            decoration: InputDecoration(
                              hintText: 'Search...',
                              prefixIcon: Icon(Icons.search),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8.0),
                                borderSide: BorderSide(color: Colors.grey.shade300),
                              ),
                              filled: true,
                              fillColor: Colors.grey.shade200,
                            ),
                            onTap: () => onSearchFocus(true),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: Icon(Icons.person_outline),
                            onPressed: () {},
                          ),
                          IconButton(
                            icon: Icon(Icons.favorite_border),
                            onPressed: () {},
                          ),
                          IconButton(
                            icon: Icon(Icons.shopping_bag),
                            onPressed: () {},
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
          SectionBar(
            categories: ['WOMEN', 'CURVE', 'MEN', 'KIDS', 'BEAUTY'],
            selectedCategory: 'WOMEN',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }
}