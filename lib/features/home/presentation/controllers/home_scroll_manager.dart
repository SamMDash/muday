import 'package:flutter/material.dart';
import '../constants/home_screen_constants.dart';

class HomeScrollManager {
  final ScrollController scrollController = ScrollController();
  
  // Remove the single GlobalKey and use a map to store positions instead
  
  // Scroll-based state
  final ValueNotifier<bool> showScrollToTop = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isCategorySticky = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isQuickFilterSticky = ValueNotifier<bool>(false);
  final ValueNotifier<double> shopTheLatestPosition = ValueNotifier<double>(double.infinity);
  
  HomeScrollManager() {
    _initScrollListener();
  }
  
  void _initScrollListener() {
    scrollController.addListener(() {
      final newShowScrollToTop = scrollController.position.pixels > HomeScreenConstants.scrollToTopThreshold;
      final newIsCategorySticky = scrollController.position.pixels > HomeScreenConstants.stickyHeaderThreshold;
      
      if (shopTheLatestPosition.value == double.infinity) {
        _captureShopLatestPosition();
      }
      
      // Ensure we have a valid shop latest position for sticky header calculation
      final shopLatestPos = shopTheLatestPosition.value != double.infinity 
          ? shopTheLatestPosition.value 
          : 2000; // Default fallback position
      
      // Calculate quick filter sticky position with better boundaries check
      final newIsQuickFilterSticky = scrollController.position.hasPixels && 
          scrollController.position.pixels >= (shopLatestPos - _calculateDynamicTopOffset());

      if (showScrollToTop.value != newShowScrollToTop) {
        showScrollToTop.value = newShowScrollToTop;
      }
      
      if (isCategorySticky.value != newIsCategorySticky) {
        isCategorySticky.value = newIsCategorySticky;
      }
      
      if (isQuickFilterSticky.value != newIsQuickFilterSticky) {
        isQuickFilterSticky.value = newIsQuickFilterSticky;
      }
    });
  }
    // Updated to not use the direct global key reference
  void _captureShopLatestPosition() {
    // This method is now a no-op since we're using individual keys per tab
    // Position calculation is done in the _buildTabContent method
  }
  
  double _calculateDynamicTopOffset() {
    return isCategorySticky.value 
        ? HomeScreenConstants.stickyTopOffset 
        : HomeScreenConstants.defaultTopOffset;
  }
  
  void scrollToTop() {
    scrollController.animateTo(
      0,
      duration: Duration(milliseconds: HomeScreenConstants.scrollAnimationDuration),
      curve: Curves.easeInOut,
    );
  }
    void refreshPositions() {
    // No longer need to capture position since each tab manages its own key
    // This method is kept for API compatibility
  }
  
  void dispose() {
    scrollController.dispose();
    showScrollToTop.dispose();
    isCategorySticky.dispose();
    isQuickFilterSticky.dispose();
    shopTheLatestPosition.dispose();
  }
}