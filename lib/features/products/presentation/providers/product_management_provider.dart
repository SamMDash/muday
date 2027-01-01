import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/services/product_management_service.dart';
import 'package:zemen/core/utils/app_logger.dart';

final logger = AppLogger.getModuleLogger('ProductMgmtProvider');

/// States for the product management process
enum ProductManagementState { initial, loading, success, error }

/// Product management notifier state class
class ProductManagementNotifierState {
  final ProductManagementState state;
  final String? errorMessage;
  final List<Product> managedProducts;

  ProductManagementNotifierState({
    this.state = ProductManagementState.initial,
    this.errorMessage,
    this.managedProducts = const [],
  });

  ProductManagementNotifierState copyWith({
    ProductManagementState? state,
    String? errorMessage,
    List<Product>? managedProducts,
  }) {
    return ProductManagementNotifierState(
      state: state ?? this.state,
      errorMessage: errorMessage,
      managedProducts: managedProducts ?? this.managedProducts,
    );
  }
}

/// Provider for product management
final productManagementProvider = StateNotifierProvider<
  ProductManagementNotifier,
  ProductManagementNotifierState
>(
  (ref) =>
      ProductManagementNotifier(ref.read(productManagementServiceProvider)),
);

/// Notifier class for managing products
class ProductManagementNotifier
    extends StateNotifier<ProductManagementNotifierState> {
  final ProductManagementService _productService;

  ProductManagementNotifier(this._productService)
    : super(ProductManagementNotifierState());

  /// Add a new product
  Future<Product?> addProduct(Map<String, dynamic> productData) async {
    state = state.copyWith(
      state: ProductManagementState.loading,
      errorMessage: null,
    );

    try {
      final product = await _productService.addProduct(productData);

      state = state.copyWith(
        state: ProductManagementState.success,
        managedProducts: [...state.managedProducts, product],
      );

      return product;
    } catch (e) {
      logger.e('Error adding product: $e');
      state = state.copyWith(
        state: ProductManagementState.error,
        errorMessage: e.toString(),
      );
      return null;
    }
  }

  /// Update an existing product
  Future<Product?> updateProduct(
    String productId,
    Map<String, dynamic> productData,
  ) async {
    state = state.copyWith(
      state: ProductManagementState.loading,
      errorMessage: null,
    );

    try {
      final product = await _productService.updateProduct(
        productId,
        productData,
      );

      // Update the product in the list
      final updatedProducts =
          state.managedProducts.map((p) {
            return p.id == productId ? product : p;
          }).toList();

      state = state.copyWith(
        state: ProductManagementState.success,
        managedProducts: updatedProducts,
      );

      return product;
    } catch (e) {
      logger.e('Error updating product: $e');
      state = state.copyWith(
        state: ProductManagementState.error,
        errorMessage: e.toString(),
      );
      return null;
    }
  }

  /// Delete a product
  Future<bool> deleteProduct(String productId) async {
    state = state.copyWith(
      state: ProductManagementState.loading,
      errorMessage: null,
    );

    try {
      final success = await _productService.deleteProduct(productId);

      if (success) {
        // Remove the product from the list
        final updatedProducts =
            state.managedProducts.where((p) => p.id != productId).toList();

        state = state.copyWith(
          state: ProductManagementState.success,
          managedProducts: updatedProducts,
        );
      }

      return success;
    } catch (e) {
      logger.e('Error deleting product: $e');
      state = state.copyWith(
        state: ProductManagementState.error,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  /// Upload product image
  Future<String?> uploadProductImage(File imageFile) async {
    state = state.copyWith(
      state: ProductManagementState.loading,
      errorMessage: null,
    );

    try {
      final imageUrl = await _productService.uploadProductImage(imageFile);

      state = state.copyWith(state: ProductManagementState.success);

      return imageUrl;
    } catch (e) {
      logger.e('Error uploading image: $e');
      state = state.copyWith(
        state: ProductManagementState.error,
        errorMessage: e.toString(),
      );
      return null;
    }
  }

  /// Pause or reactivate a seller-owned listing without changing moderation or stock.
  Future<Product?> setListingState(String productId, String listingState) async {
    state = state.copyWith(
      state: ProductManagementState.loading,
      errorMessage: null,
    );
    try {
      final product = await _productService.setListingState(productId, listingState);
      final updatedProducts = state.managedProducts
          .map((item) => item.id == productId ? product : item)
          .toList();
      state = state.copyWith(
        state: ProductManagementState.success,
        managedProducts: updatedProducts,
      );
      return product;
    } catch (e) {
      logger.e('Error changing listing visibility: $e');
      state = state.copyWith(
        state: ProductManagementState.error,
        errorMessage: e.toString(),
      );
      return null;
    }
  }

  /// Update product status (approve/reject)
  Future<Product?> updateProductStatus(
    String productId,
    String status, [
    String? rejectionReason,
  ]) async {
    state = state.copyWith(
      state: ProductManagementState.loading,
      errorMessage: null,
    );

    try {
      final product = await _productService.updateProductStatus(
        productId,
        status,
        rejectionReason,
      );

      // Update the product in the list
      final updatedProducts =
          state.managedProducts.map((p) {
            return p.id == productId ? product : p;
          }).toList();

      state = state.copyWith(
        state: ProductManagementState.success,
        managedProducts: updatedProducts,
      );

      return product;
    } catch (e) {
      logger.e('Error updating product status: $e');
      state = state.copyWith(
        state: ProductManagementState.error,
        errorMessage: e.toString(),
      );
      return null;
    }
  }

  /// Load products and update the managed products list
  void loadProducts(List<Product> products) {
    state = state.copyWith(
      state: ProductManagementState.success,
      managedProducts: products,
    );
  }

  /// Reset the state
  void resetState() {
    state = ProductManagementNotifierState();
  }
}
