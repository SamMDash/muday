import 'package:flutter/material.dart';

class SubcategoryBar extends StatelessWidget {
  final List<String> subcategories;
  final TextStyle? style; // Added a style parameter to customize text style

  const SubcategoryBar({
    required this.subcategories,
    this.style, // Added style to the constructor
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scrollController = ScrollController();

    return Container(
      margin: const EdgeInsets.only(top: 5),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.chevron_left, color: theme.iconTheme.color),
            onPressed: () {
              scrollController.animateTo(
                scrollController.position.minScrollExtent,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              );
            },
          ),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              controller: scrollController,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: MediaQuery.of(context).size.width),
                child: Row(
                  children: subcategories.map((subcategory) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 10, bottom: 5),
                      child: Text(
                        subcategory,
                        style: style ?? TextStyle( // Use the provided style or fallback to default
                          fontSize: 10,
                          color: theme.textTheme.bodyLarge?.color,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.chevron_right, color: theme.iconTheme.color),
            onPressed: () {
              scrollController.animateTo(
                scrollController.position.maxScrollExtent,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              );
            },
          ),
        ],
      ),
    );
  }
}