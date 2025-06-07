import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/navigation_provider.dart';
import '../models/navigation_models.dart';

/// Navigation Provider that integrates with Riverpod
final navigationProvider = ChangeNotifierProvider<NavigationProvider>((ref) {
  return NavigationProvider();
});

/// Provider for navigation initialization - use this to initialize navigation
final navigationInitProvider = FutureProvider<void>((ref) async {
  // Don't call initialize here as it causes provider modification during initialization
  // Initialize manually when needed
  return;
});

/// Async provider for brands list from navigation data
final navigationBrandsProvider = FutureProvider<List<Brand>>((ref) async {
  final navProvider = ref.read(navigationProvider);
  if (navProvider.brands.isEmpty) {
    await navProvider.fetchBrands();
  }
  return navProvider.brands;
});

/// Provider for selected brand from navigation - synchronous
final selectedNavigationBrandProvider = Provider<Brand?>((ref) {
  final navProvider = ref.watch(navigationProvider);
  return navProvider.selectedBrand;
});

/// Async provider for selected brand categories
final selectedBrandNavigationProvider = FutureProvider<List<SecondaryCategory>>((ref) async {
  final navProvider = ref.read(navigationProvider);
  if (navProvider.navigationData == null) {
    await navProvider.fetchCompleteNavigation();
  }
  return navProvider.getSelectedBrandCategories();
});

/// Provider for brand navigation data
final brandNavigationProvider = Provider.family<BrandNavigation?, String>((ref, brandCategory) {
  final navProvider = ref.watch(navigationProvider);
  return navProvider.getBrandNavigation(brandCategory);
});

/// Provider for navigation search results
final navigationSearchProvider = Provider<List<SearchResult>>((ref) {
  final navProvider = ref.watch(navigationProvider);
  return navProvider.searchResults;
});

/// Provider for navigation loading state
final navigationLoadingProvider = Provider<bool>((ref) {
  final navProvider = ref.watch(navigationProvider);
  return navProvider.isLoading;
});

/// Provider for navigation error state
final navigationErrorProvider = Provider<String?>((ref) {
  final navProvider = ref.watch(navigationProvider);
  return navProvider.error;
});
