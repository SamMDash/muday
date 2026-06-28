import 'package:flutter/material.dart';
import '../../core/utilities/performance_utility.dart';

/// An optimized ListView wrapper that provides performance enhancements:
/// - Automatic cache extent optimization
/// - RepaintBoundary for items
/// - Semantic indexing
/// - Keep alives for better scrolling performance
/// - ValueKey for items to improve widget reuse
class OptimizedListView<T> extends StatelessWidget {
  final List<T> items;
  final Widget Function(BuildContext context, T item, int index) itemBuilder;
  final EdgeInsetsGeometry? padding;
  final ScrollPhysics? physics;
  final bool shrinkWrap;
  final Axis scrollDirection;
  final bool addRepaintBoundaries;
  final bool addSemanticIndexes;
  final bool addAutomaticKeepAlives;
  final String? semanticChildCount;
  final ScrollController? controller;
  final bool reverse;
  final Widget? emptyState;

  const OptimizedListView({
    super.key,
    required this.items,
    required this.itemBuilder,
    this.padding,
    this.physics,
    this.shrinkWrap = false,
    this.scrollDirection = Axis.vertical,
    this.addRepaintBoundaries = true,
    this.addSemanticIndexes = true,
    this.addAutomaticKeepAlives = true,
    this.semanticChildCount,
    this.controller,
    this.reverse = false,
    this.emptyState,
  });

  @override
  Widget build(BuildContext context) {
    // Show empty state if no items
    if (items.isEmpty && emptyState != null) {
      return emptyState!;
    }

    return ListView.builder(
      // ignore: deprecated_member_use
      cacheExtent: PerformanceUtility.getOptimalCacheExtent(context),
      controller: controller,
      padding: padding,
      physics: physics,
      shrinkWrap: shrinkWrap,
      scrollDirection: scrollDirection,
      reverse: reverse,
      itemCount: items.length,
      addAutomaticKeepAlives: addAutomaticKeepAlives,
      addRepaintBoundaries: addRepaintBoundaries,
      addSemanticIndexes: addSemanticIndexes,
      semanticChildCount:
          semanticChildCount != null
              ? int.tryParse(semanticChildCount!) ?? items.length
              : items.length,
      itemBuilder: (context, index) {
        final item = items[index];

        if (addRepaintBoundaries) {
          return RepaintBoundary(
            key: ValueKey('optimized_list_item_$index'),
            child: itemBuilder(context, item, index),
          );
        }

        return itemBuilder(context, item, index);
      },
    );
  }
}

/// An optimized GridView wrapper with similar performance enhancements
class OptimizedGridView<T> extends StatelessWidget {
  final List<T> items;
  final Widget Function(BuildContext context, T item, int index) itemBuilder;
  final SliverGridDelegate gridDelegate;
  final EdgeInsetsGeometry? padding;
  final ScrollPhysics? physics;
  final bool shrinkWrap;
  final Axis scrollDirection;
  final bool addRepaintBoundaries;
  final bool addSemanticIndexes;
  final bool addAutomaticKeepAlives;
  final String? semanticChildCount;
  final ScrollController? controller;
  final bool reverse;
  final Widget? emptyState;

  const OptimizedGridView({
    super.key,
    required this.items,
    required this.itemBuilder,
    required this.gridDelegate,
    this.padding,
    this.physics,
    this.shrinkWrap = false,
    this.scrollDirection = Axis.vertical,
    this.addRepaintBoundaries = true,
    this.addSemanticIndexes = true,
    this.addAutomaticKeepAlives = true,
    this.semanticChildCount,
    this.controller,
    this.reverse = false,
    this.emptyState,
  });

  @override
  Widget build(BuildContext context) {
    // Show empty state if no items
    if (items.isEmpty && emptyState != null) {
      return emptyState!;
    }

    return GridView.builder(
      // ignore: deprecated_member_use
      cacheExtent: PerformanceUtility.getOptimalCacheExtent(context),
      controller: controller,
      padding: padding,
      physics: physics,
      shrinkWrap: shrinkWrap,
      scrollDirection: scrollDirection,
      reverse: reverse,
      gridDelegate: gridDelegate,
      itemCount: items.length,
      addAutomaticKeepAlives: addAutomaticKeepAlives,
      addRepaintBoundaries: addRepaintBoundaries,
      addSemanticIndexes: addSemanticIndexes,
      semanticChildCount:
          semanticChildCount != null
              ? int.tryParse(semanticChildCount!) ?? items.length
              : items.length,
      itemBuilder: (context, index) {
        final item = items[index];

        if (addRepaintBoundaries) {
          return RepaintBoundary(
            key: ValueKey('optimized_grid_item_$index'),
            child: itemBuilder(context, item, index),
          );
        }

        return itemBuilder(context, item, index);
      },
    );
  }
}

/// Performance-optimized SliverList for use in CustomScrollView
class OptimizedSliverList<T> extends StatelessWidget {
  final List<T> items;
  final Widget Function(BuildContext context, T item, int index) itemBuilder;
  final bool addRepaintBoundaries;
  final bool addSemanticIndexes;
  final bool addAutomaticKeepAlives;

  const OptimizedSliverList({
    super.key,
    required this.items,
    required this.itemBuilder,
    this.addRepaintBoundaries = true,
    this.addSemanticIndexes = true,
    this.addAutomaticKeepAlives = true,
  });

  @override
  Widget build(BuildContext context) {
    return SliverList.builder(
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];

        if (addRepaintBoundaries) {
          return RepaintBoundary(
            key: ValueKey('optimized_sliver_item_$index'),
            child: itemBuilder(context, item, index),
          );
        }

        return itemBuilder(context, item, index);
      },
    );
  }
}
