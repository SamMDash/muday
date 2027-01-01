import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/core/utils/app_logger.dart';
import 'package:zemen/app/config/config.dart';

final logger = AppLogger.getModuleLogger('ProductMgmt');

final productManagementServiceProvider = Provider<ProductManagementService>((
  ref,
) {
  return ProductManagementService(
    client: Supabase.instance.client,
    productService: ref.read(productServiceProvider),
  );
});

class ProductManagementService {
  final SupabaseClient _client;

  ProductManagementService({
    SupabaseClient? client,
    ProductService? productService,
  }) : _client = client ?? Supabase.instance.client;

  Future<bool> _isCurrentUserAdmin() async {
    final user = _client.auth.currentUser;
    if (user == null) return false;

    final profile = await _client
        .from('profiles')
        .select('role')
        .eq('id', user.id)
        .maybeSingle();

    return profile != null && profile['role'] == 'admin';
  }

  Future<Map<String, dynamic>> _ensureCanManageProduct(String productId) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('Not authenticated');
    }

    final product = await _client
        .from('products')
        .select('seller_id, status, listing_state')
        .eq('id', productId)
        .maybeSingle();

    if (product == null) {
      throw Exception('Product not found');
    }

    final sellerId = product['seller_id'] as String?;
    if (sellerId == user.id) return Map<String, dynamic>.from(product);

    if (await _isCurrentUserAdmin()) return Map<String, dynamic>.from(product);

    throw Exception('You can only manage your own products');
  }

  /// Prepares product data by mapping camelCase keys to snake_case and filtering
  /// to only include columns that exist in the database table to prevent insertion failures.
  /// Also ensures array fields are properly formatted for Postgres.
  Map<String, dynamic> _prepareProductData(Map<String, dynamic> rawData) {
    final keyMappings = {
      'pricingStrategy': 'pricing_strategy',
      'countInStock': 'count_in_stock',
      'availabilityStatus': 'availability_status',
      'listingState': 'listing_state',
      'mainCategory': 'main_category',
      'subcategory': 'subcategory',
      'productBrand': 'product_brand',
      'thumbnailUrl': 'thumbnail_url',
      'isNewArrival': 'is_new_arrival',
      'isBestseller': 'is_bestseller',
      'isOnSale': 'is_on_sale',
      'careInstructions': 'care_instructions',
      'rejectionReason': 'rejection_reason',
      'sellerId': 'seller_id',
      'sellerPhone': 'seller_phone',
      'sellerWebsite': 'seller_website',
      'sellerInstagram': 'seller_instagram',
      'createdAt': 'created_at',
      'updatedAt': 'updated_at',
    };

    final Map<String, dynamic> converted = {};
    rawData.forEach((key, value) {
      final mappedKey = keyMappings[key] ?? key;
      converted[mappedKey] = value;
    });

    converted['main_category'] ??= converted['brand'];
    converted['subcategory'] ??= converted['category'];

    final allowedColumns = {
      'id',
      'name',
      'description',
      'price',
      'currency',
      'category',
      'brand',
      'main_category',
      'subcategory',
      'product_brand',
      'manufacturer',
      'pricing_strategy',
      'section',
      'material',
      'style',
      'occasion',
      'specifications',
      'care_instructions',
      'features',
      'images',
      'thumbnail_url',
      'count_in_stock',
      'availability_status',
      'listing_state',
      'rating',
      'num_reviews',
      'tags',
      'discount',
      'status',
      'seller_id',
      'rejection_reason',
      'sku',
      'slug',
      'is_new_arrival',
      'is_bestseller',
      'is_on_sale',
      'created_at',
      'updated_at',
    };

    final prepared = <String, dynamic>{};
    converted.forEach((key, value) {
      if (allowedColumns.contains(key)) {
        // Ensure array fields are properly handled for Postgres
        if ((key == 'images' || key == 'tags' || key == 'specifications' || 
             key == 'care_instructions' || key == 'features' || key == 'occasion') && 
            value is List) {
          // Keep as list - Supabase client should handle conversion
          prepared[key] = value;
          logger.d('Array field $key: ${value.length} items');
        } else {
          prepared[key] = value;
        }
      } else {
        logger.w('Filtered out invalid/non-existent product column: $key');
      }
    });

    logger.d('Prepared product data with images: ${prepared["images"]}');
    return prepared;
  }

  /// Add a new product
  Future<Product> addProduct(Map<String, dynamic> productData) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw Exception('Not authenticated');

      final preparedData = _prepareProductData(productData);
      // Server-managed identity, moderation and timestamps are never accepted
      // from the product form.
      preparedData.remove('id');
      preparedData.remove('listing_state');
      preparedData.remove('rejection_reason');
      preparedData.remove('created_at');
      preparedData.remove('updated_at');

      // New seller submissions always enter moderation as pending.
      preparedData['status'] = 'pending';
      preparedData['seller_id'] = user.id;

      final response =
          await _client.from('products').insert(preparedData).select().single();
      return Product.fromJson(response);
    } catch (e) {
      logger.e('Add product error in Supabase: $e');
      rethrow;
    }
  }

  /// Update an existing product
  Future<Product> updateProduct(
    String productId,
    Map<String, dynamic> productData,
  ) async {
    try {
      final existingProduct = await _ensureCanManageProduct(productId);
      final isAdmin = await _isCurrentUserAdmin();
      final preparedData = _prepareProductData(productData);
      // Moderation and ownership fields are changed only through dedicated,
      // authorized workflows; ordinary seller edits cannot change them.
      preparedData.remove('id');
      preparedData.remove('seller_id');
      // Listing visibility has its own dedicated action; product edits must not
      // silently pause or reactivate a listing.
      preparedData.remove('listing_state');
      if (!isAdmin && ['approved', 'rejected'].contains(existingProduct['status'])) {
        // Seller edits must return moderated listings to the review queue.
        preparedData['status'] = 'pending';
        preparedData['rejection_reason'] = null;
      } else {
        preparedData.remove('status');
        preparedData.remove('rejection_reason');
      }
      preparedData.remove('created_at');
      preparedData.remove('updated_at');

      if (preparedData.isEmpty) {
        throw ArgumentError('There are no editable product fields to update.');
      }

      preparedData['updated_at'] = DateTime.now().toUtc().toIso8601String();
      final response =
          await _client
              .from('products')
              .update(preparedData)
              .eq('id', productId)
              .select()
              .single();
      return Product.fromJson(response);
    } catch (e) {
      logger.e('Update product error in Supabase: $e');
      rethrow;
    }
  }

  /// Pause or reactivate a seller-owned listing without changing its moderation state or stock.
  Future<Product> setListingState(String productId, String listingState) async {
    if (!{'active', 'paused'}.contains(listingState)) {
      throw ArgumentError.value(listingState, 'listingState', 'Unsupported listing state');
    }
    final existingProduct = await _ensureCanManageProduct(productId);
    final isAdmin = await _isCurrentUserAdmin();
    if (!isAdmin && existingProduct['status'] != 'approved') {
      throw StateError('Only approved listings can be paused or reactivated.');
    }
    final response = await _client
        .from('products')
        .update({
          'listing_state': listingState,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', productId)
        .select()
        .single();
    return Product.fromJson(response);
  }

  /// Delete a product
  Future<bool> deleteProduct(String productId) async {
    try {
      await _ensureCanManageProduct(productId);
      final deleted = await _client
          .from('products')
          .delete()
          .eq('id', productId)
          .select('id')
          .maybeSingle();
      if (deleted == null) {
        throw StateError('Product was not deleted. Check account permissions and try again.');
      }
      return true;
    } catch (e) {
      logger.e('Delete product error in Supabase: $e');
      rethrow;
    }
  }

  /// Update product status (approve/reject)
  Future<Product> updateProductStatus(
    String productId,
    String status, [
    String? rejectionReason,
  ]) async {
    try {
      const allowedStatuses = {'pending', 'approved', 'rejected'};
      if (!allowedStatuses.contains(status)) {
        throw ArgumentError.value(status, 'status', 'Unsupported product moderation status');
      }
      if (status == 'rejected' && (rejectionReason == null || rejectionReason.trim().isEmpty)) {
        throw ArgumentError.value(rejectionReason, 'rejectionReason', 'A rejection reason is required');
      }
      if (!await _isCurrentUserAdmin()) {
        throw Exception('Only admins can approve or reject products');
      }

      final response = await _client
          .from('products')
          .update({
            'status': status,
            'rejection_reason': status == 'rejected' ? rejectionReason!.trim() : null,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', productId)
          .select()
          .maybeSingle();
      if (response == null) {
        throw StateError('Product was not updated. Check administrator access.');
      }
      return Product.fromJson(response);
    } catch (e) {
      logger.e('Update product status error in Supabase: $e');
      rethrow;
    }
  }

  /// Get seller products
  Future<List<Product>> getSellerProducts(String sellerId) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw Exception('Not authenticated');

      if (user.id != sellerId && !await _isCurrentUserAdmin()) {
        throw Exception('You can only view your own products');
      }

      final response = await _client
          .from('products')
          .select()
          .eq('seller_id', sellerId)
          .order('created_at', ascending: false);

      final List<dynamic> data = response;
      return data.map((json) => Product.fromJson(json)).toList();
    } catch (e) {
      logger.e('Error fetching seller products from Supabase: $e');
      rethrow;
    }
  }

  /// Upload image to Cloudinary
  Future<String> uploadProductImage(File file) async {
    try {
      final cloudName = CloudinaryConfig.cloudName;
      final uploadPreset = CloudinaryConfig.productUploadPreset;
      
      if (cloudName.isEmpty) {
        throw Exception('Cloudinary Cloud Name is not configured in .env');
      }

      final url = Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');
      
      final request = http.MultipartRequest('POST', url)
        ..fields['upload_preset'] = uploadPreset
        ..files.add(await http.MultipartFile.fromPath('file', file.path));

      final response = await request.send();
      final responseData = await response.stream.toBytes();
      final responseString = String.fromCharCodes(responseData);
      final jsonResponse = jsonDecode(responseString);

      if (response.statusCode == 200) {
        // We can store the full secure_url or just the public_id
        // Storing the full URL is safer for cross-platform compatibility
        return jsonResponse['secure_url'];
      } else {
        throw Exception('Cloudinary upload failed: ${jsonResponse['error']['message']}');
      }
    } catch (e) {
      logger.e('Error uploading product image to Cloudinary: $e');
      rethrow;
    }
  }

  Future<String> uploadProductImageFromXFile(XFile xFile) async {
    return await uploadProductImage(File(xFile.path));
  }
}

