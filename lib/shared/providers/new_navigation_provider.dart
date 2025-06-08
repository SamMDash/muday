import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/navigation_models.dart';
import '../services/navigation_service.dart';

/// Navigation data provider - fetches complete navigation structure
final navigationProvider = FutureProvider<NavigationData>((ref) async {
  final response = await NavigationService.getCompleteNavigation();
  return response.data;
});

/// Selected brand provider - manages brand selection state
final selectedBrandProvider = StateNotifierProvider<SelectedBrandNotifier, String>((ref) {
  return SelectedBrandNotifier();
});

/// Brands list provider - provides list of available brands
final brandsProvider = Provider<List<Brand>>((ref) {
  final navigationAsync = ref.watch(navigationProvider);
  return navigationAsync.when(
    data: (navigationData) => navigationData.getBrandsList(),
    loading: () => [],
    error: (_, __) => [],
  );
});

/// Secondary categories provider for selected brand
final selectedBrandCategoriesProvider = Provider<List<SecondaryCategory>>((ref) {
  final navigationAsync = ref.watch(navigationProvider);
  final selectedBrand = ref.watch(selectedBrandProvider);
  
  return navigationAsync.when(
    data: (navigationData) => navigationData.getSecondaryCategories(selectedBrand),
    loading: () => [],
    error: (_, __) => [],
  );
});

/// Search provider for navigation search functionality
final navigationSearchProvider = StateNotifierProvider<NavigationSearchNotifier, NavigationSearchState>((ref) {
  return NavigationSearchNotifier();
});

/// Selected brand notifier - manages the currently selected brand
class SelectedBrandNotifier extends StateNotifier<String> {
  SelectedBrandNotifier() : super('women'); // Default to women
  
  void selectBrand(String brandCategory) {
    state = brandCategory;
  }
}

/// Navigation search state
class NavigationSearchState {
  final List<SearchResult> results;
  final bool isLoading;
  final String? error;
  final String query;

  NavigationSearchState({
    this.results = const [],
    this.isLoading = false,
    this.error,
    this.query = '',
  });

  NavigationSearchState copyWith({
    List<SearchResult>? results,
    bool? isLoading,
    String? error,
    String? query,
  }) {
    return NavigationSearchState(
      results: results ?? this.results,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      query: query ?? this.query,
    );
  }
}

/// Navigation search notifier
class NavigationSearchNotifier extends StateNotifier<NavigationSearchState> {
  NavigationSearchNotifier() : super(NavigationSearchState());

  Future<void> search(String query) async {
    if (query.trim().isEmpty) {
      state = NavigationSearchState();
      return;
    }

    state = state.copyWith(isLoading: true, query: query, error: null);

    try {
      final results = await NavigationService.searchNavigation(query);
      state = state.copyWith(
        results: results,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        error: e.toString(),
        isLoading: false,
      );
    }
  }

  void clearSearch() {
    state = NavigationSearchState();
  }
}
