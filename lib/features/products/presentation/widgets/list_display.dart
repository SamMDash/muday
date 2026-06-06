import 'package:flutter/material.dart';
import '../../../../core/utilities/performance_utility.dart';

class ListDisplay<T> extends StatelessWidget {
  final List<T> items;
  final Widget Function(BuildContext, T) itemBuilder;
  final String emptyMessage;
  final bool scrollable;
  final int? maxItems; // Made optional

  const ListDisplay({
    super.key,
    required this.items,
    required this.itemBuilder,
    this.emptyMessage = 'No items available',
    this.scrollable = false,
    this.maxItems, // Optional parameter
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Center(
        child: Text(
          emptyMessage,
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey[600],
            fontStyle: FontStyle.italic,
          ),
        ),
      );
    }

    // Apply maxItems limit only if specified
    final displayItems =
        maxItems != null ? items.take(maxItems!).toList() : items;

    // Create appropriate list based on scrollability
    return scrollable
        ? ListView.builder(
          scrollCacheExtent: ScrollCacheExtent.pixels(PerformanceUtility.getOptimalCacheExtent(context)), shrinkWrap: true,
          physics: const ClampingScrollPhysics(),
          itemCount: displayItems.length,
          addAutomaticKeepAlives: true,
          addRepaintBoundaries: true,
          addSemanticIndexes: true,
          itemBuilder: (context, index) {
            // Use RepaintBoundary for better performance
            return RepaintBoundary(
              key: ValueKey('list_item_$index'),
              child: itemBuilder(context, displayItems[index]),
            );
          },
        )
        : Column(
          children:
              displayItems.map((item) => itemBuilder(context, item)).toList(),
        );
  }
}
