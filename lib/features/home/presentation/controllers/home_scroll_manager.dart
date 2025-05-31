import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'dart:async';
import '../constants/home_screen_constants.dart';

/// A scroll manager that handles various scroll-based behaviors in the home screen.
/// 
/// This class manages:
/// - Scroll position tracking for sticky headers
/// - Threshold-based UI state changes
/// - Animation of scrolling to specific positions
/// - Cleanup of scroll resources
/// - Memory-efficient scroll handling with debouncing
class HomeScrollManager {
  /// Main scroll controller for the home screen
  final ScrollController scrollController = ScrollController();
  
  /// Notifies when the scroll-to-top button should be shown
  final ValueNotifier<bool> showScrollToTop = ValueNotifier<bool>(false);
  
  /// Notifies when the category section should be sticky
  final ValueNotifier<bool> isCategorySticky = ValueNotifier<bool>(false);
  
  /// Notifies when the quick filter section should be sticky
  final ValueNotifier<bool> isQuickFilterSticky = ValueNotifier<bool>(false);
  
  /// Stores the vertical position of the Shop The Latest section
  final ValueNotifier<double> shopTheLatestPosition = ValueNotifier<double>(double.infinity);
  
  /// Stores the last known scroll position for restoration
  double _lastKnownScrollPosition = 0;
  
  /// Stores tab-specific scroll positions
  final Map<String, double> _tabScrollPositions = {};
  
  /// Debouncer for scroll events to improve performance
  Timer? _scrollDebouncer;
  
  /// Flag to track if debugging is enabled
  final bool _debugMode = false;
  
  /// Creates a new instance of [HomeScrollManager] and initializes listeners
  HomeScrollManager() {
    _initScrollListener();
  }
  
  /// Initializes the scroll listener to update UI state based on scroll position
  void _initScrollListener() {
    scrollController.addListener(_handleScroll);
  }
  
  /// Handles scroll events and updates UI state values
  /// Uses debouncing to prevent excessive updates
  void _handleScroll() {
    if (!scrollController.hasClients) return;
    
    // Save last position for potential restoration
    _lastKnownScrollPosition = scrollController.position.pixels;
    
    // Cancel previous debounce timer if it exists
    _scrollDebouncer?.cancel();
    
    // Debounce scroll events to improve performance
    _scrollDebouncer = Timer(const Duration(milliseconds: 10), () {
      _updateScrollStates();
    });
  }
  
  /// Updates all scroll-based state values
  void _updateScrollStates() {
    if (!scrollController.hasClients) return;
    
    final currentScrollPosition = scrollController.position.pixels;
    _logDebug('Current scroll position: $currentScrollPosition');
    
    // Update scroll-to-top button visibility
    final newShowScrollToTop = currentScrollPosition > HomeScreenConstants.scrollToTopThreshold;
    if (showScrollToTop.value != newShowScrollToTop) {
      showScrollToTop.value = newShowScrollToTop;
      _logDebug('Show scroll to top: $newShowScrollToTop');
    }
    
    // Update category sticky state
    final newIsCategorySticky = currentScrollPosition > HomeScreenConstants.stickyHeaderThreshold;
    if (isCategorySticky.value != newIsCategorySticky) {
      isCategorySticky.value = newIsCategorySticky;
      _logDebug('Is category sticky: $newIsCategorySticky');
    }
    
    // Try to capture shop latest position if not set yet
    if (shopTheLatestPosition.value == double.infinity) {
      _captureShopLatestPosition();
    }
    
    // Calculate sticky filter state using safe position value
    final shopLatestPos = _getSafeShopLatestPosition();
    final dynamicOffset = _calculateDynamicTopOffset();
    final stickyThreshold = shopLatestPos - dynamicOffset;
    
    final newIsQuickFilterSticky = scrollController.position.hasPixels && 
        currentScrollPosition >= stickyThreshold;
    
    if (isQuickFilterSticky.value != newIsQuickFilterSticky) {
      isQuickFilterSticky.value = newIsQuickFilterSticky;
      _logDebug('Is quick filter sticky: $newIsQuickFilterSticky (threshold: $stickyThreshold)');
    }
  }
  
  /// Logs debug messages when debug mode is enabled
  void _logDebug(String message) {
    if (_debugMode) {
      Logger('HomeScrollManager: $message');
    }
  }
  
  /// Returns a safe position value for Shop The Latest section
  double _getSafeShopLatestPosition() {
    return shopTheLatestPosition.value != double.infinity 
      ? shopTheLatestPosition.value 
      : 2000; // Default fallback position
  }
    
  /// This method is called to capture the position of Shop The Latest section
  void _captureShopLatestPosition() {
    // Position capturing now happens in tab content
  }
  
  /// Calculates the dynamic top offset based on category sticky state
  double _calculateDynamicTopOffset() {
    return isCategorySticky.value 
        ? HomeScreenConstants.stickyTopOffset 
        : HomeScreenConstants.defaultTopOffset;
  }
  
  /// Animates scrolling to the top of the screen
  void scrollToTop() {
    if (!scrollController.hasClients) return;
    
    scrollController.animateTo(
      0,
      duration: Duration(milliseconds: HomeScreenConstants.scrollAnimationDuration),
      curve: Curves.easeInOut,
    );
  }
  
  /// Scrolls to a specific position with animation
  void scrollToPosition(double position) {
    if (!scrollController.hasClients) return;
    
    scrollController.animateTo(
      position,
      duration: Duration(milliseconds: HomeScreenConstants.scrollAnimationDuration),
      curve: Curves.easeInOut,
    );
  }
  
  /// Updates the position of the Shop The Latest section
  void updateShopLatestPosition(double position) {
    if (position > 0) {
      shopTheLatestPosition.value = position;
      _logDebug('Updated Shop The Latest position: $position');
    }
  }
  
  /// Saves the scroll position for a specific tab
  void saveScrollPosition(String tabId) {
    if (scrollController.hasClients) {
      _tabScrollPositions[tabId] = scrollController.position.pixels;
      _logDebug('Saved scroll position for tab $tabId: ${_tabScrollPositions[tabId]}');
    }
  }
  
  /// Restores the scroll position for a specific tab
  void restoreScrollPosition(String tabId) {
    if (!scrollController.hasClients) return;
    
    final savedPosition = _tabScrollPositions[tabId];
    if (savedPosition != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        scrollController.jumpTo(savedPosition);
        _logDebug('Restored scroll position for tab $tabId: $savedPosition');
      });
    }
  }
  
  /// Restores the last known scroll position
  void restoreLastPosition() {
    if (!scrollController.hasClients || _lastKnownScrollPosition == 0) return;
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      scrollController.jumpTo(_lastKnownScrollPosition);
      _logDebug('Restored last known scroll position: $_lastKnownScrollPosition');
    });
  }
    
  /// Triggers a refresh of section positions
  void refreshPositions() {
    // Request an update of scroll states on next frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateScrollStates();
    });
  }
  
  /// Resets all scroll state to initial values
  void reset() {
    _logDebug('Resetting scroll manager state');
    showScrollToTop.value = false;
    isCategorySticky.value = false;
    isQuickFilterSticky.value = false;
    shopTheLatestPosition.value = double.infinity;
    _lastKnownScrollPosition = 0;
  }
  
  /// Cleans up resources when this manager is no longer needed
  void dispose() {
    // Cancel any pending debounce timer
    _scrollDebouncer?.cancel();
    
    // Remove listener to prevent memory leaks
    scrollController.removeListener(_handleScroll);
    scrollController.dispose();
    
    // Dispose all ValueNotifiers
    showScrollToTop.dispose();
    isCategorySticky.dispose();
    isQuickFilterSticky.dispose();
    shopTheLatestPosition.dispose();
    
    // Clear cached positions
    _tabScrollPositions.clear();
    
    _logDebug('HomeScrollManager disposed');
  }
}