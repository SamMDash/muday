import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/models/recommendation.dart';
import 'package:zemen/services/products/recommendation_service.dart';
import 'package:zemen/services/authentication/core/auth_service.dart';
import 'package:zemen/services/authentication/core/auth_state.dart';
import 'package:zemen/utils/token_storage.dart';
import 'dart:developer' as developer;

// State class to hold recommendation data
class RecommendationState {
  final List<RecommendedProduct> products;
  final bool isLoading;
  final String? error;

  RecommendationState({
    this.products = const [],
    this.isLoading = false,
    this.error,
  });

  RecommendationState copyWith({
    List<RecommendedProduct>? products,
    bool? isLoading,
    String? error,
  }) {
    return RecommendationState(
      products: products ?? this.products,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

// Notifier for recommendations
class RecommendationNotifier extends StateNotifier<RecommendationState> {
  final RecommendationService _recommendationService;
  final AuthState _authState;

  RecommendationNotifier(
    this._recommendationService,
    this._authState,
  ) : super(RecommendationState());

  Future<void> fetchRecommendations({int limit = 20}) async {
    try {
      state = state.copyWith(isLoading: true);
      
      // If authenticated, use the user's token, otherwise use guest mode
      List<RecommendedProduct> recommendations;
      
      if (_authState.isAuthenticated) {
        final token = await TokenStorage.getAccessToken();
        recommendations = await _recommendationService.fetchRecommendations(
          token: token,
          limit: limit,
        );
      } else {
        // Get non-personalized recommendations for guests
        recommendations = await _recommendationService.fetchRecommendations(
          token: null, // This will use guest recommendations
          limit: limit,
        );
      }
      
      state = state.copyWith(
        products: recommendations,
        isLoading: false,
        error: null,
      );
    } catch (e) {
      developer.log('Error fetching recommendations: $e', name: 'RecommendationNotifier');
      state = state.copyWith(
        isLoading: false,
        error: "Couldn't load recommendations: ${e.toString()}",
      );
    }
  }

  Future<void> refreshRecommendations() async {
    state = state.copyWith(isLoading: true);
    await fetchRecommendations();
  }

  Future<void> recordProductView(String productId) async {
    if (!_authState.isAuthenticated) return;
    
    try {
      final token = await TokenStorage.getAccessToken();
      if (token == null) return;
      
      await _recommendationService.recordProductView(
        productId: productId,
        token: token,
      );
    } catch (e) {
      // Silently handle errors for analytics
      developer.log('Error recording product view: $e', name: 'RecommendationNotifier');
    }
  }
}

// Provider for recommendations
final recommendationProvider = StateNotifierProvider<RecommendationNotifier, RecommendationState>((ref) {
  final authState = ref.watch(authServiceProvider);
  return RecommendationNotifier(
    RecommendationService(), 
    authState,
  );
});