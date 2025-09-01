import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:csv/csv.dart';
import 'package:http/http.dart' as http;
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/services/product_management_service.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/core/utils/app_logger.dart';

final logger = AppLogger.getModuleLogger('BulkProductOps');

/// Professional Bulk Product Operations Service
/// Handles import/export, batch updates, and mass operations
class BulkProductOperationsService {
  final String baseUrl;
  final http.Client _client;
  final ProductManagementService _productManagementService;

  BulkProductOperationsService({
    String? baseUrl,
    http.Client? client,
    ProductManagementService? productManagementService,
  }) : 
    baseUrl = baseUrl ?? ApiConfig.apiUrl,
    _client = client ?? http.Client(),
    _productManagementService = productManagementService ?? ProductManagementService();

  /// Export products to CSV format
  Future<String> exportProductsToCSV({
    List<String>? productIds,
    String? category,
    bool includeOutOfStock = true,
  }) async {
    try {
      final products = await _getProductsForExport(
        productIds: productIds,
        category: category,
        includeOutOfStock: includeOutOfStock,
      );

      final headers = [
        'ID',
        'Name',
        'Description',
        'Price',
        'Category',
        'Brand',
        'Section',
        'Colors',
        'Sizes',
        'Stock Count',
        'Rating',
        'Review Count',
        'Material',
        'Style',
        'Tags',
        'Occasions',
        'Discount',
        'SKU',
        'Status',
        'Images',
        'Created At',
        'Updated At',
      ];

      final rows = <List<String>>[headers];
      
      for (final product in products) {
        rows.add([
          product.id,
          product.name,
          product.description,
          product.price.toString(),
          product.category,
          product.brand,
          product.section,
          product.colors.join(';'),
          product.sizes.join(';'),
          product.countInStock.toString(),
          product.rating.toString(),
          product.numReviews.toString(),
          product.material,
          product.style,
          product.tags.join(';'),
          product.occasion.join(';'),
          product.discount?.toString() ?? '',
          product.sku ?? '',
          product.status,
          product.images.join(';'),
          product.createdAt?.toIso8601String() ?? '',
          product.updatedAt?.toIso8601String() ?? '',
        ]);
      }

      final csv = const ListToCsvConverter().convert(rows);
      logger.i('Exported ${products.length} products to CSV');
      
      return csv;
    } catch (e) {
      logger.e('Error exporting products to CSV: $e');
      rethrow;
    }
  }

  /// Import products from CSV data
  Future<BulkOperationResult> importProductsFromCSV(String csvData) async {
    try {
      final result = BulkOperationResult();
      final rows = const CsvToListConverter().convert(csvData);
      
      if (rows.isEmpty) {
        throw Exception('CSV file is empty');
      }

      final headers = rows.first.map((e) => e.toString()).toList();
      final dataRows = rows.skip(1);
      
      // Validate CSV format
      final requiredHeaders = ['Name', 'Price', 'Category', 'Brand'];
      for (final required in requiredHeaders) {
        if (!headers.contains(required)) {
          throw Exception('Missing required column: $required');
        }
      }

      // Process each row
      for (int i = 0; i < dataRows.length; i++) {
        final row = dataRows.elementAt(i);
        
        try {
          final productData = _parseCSVRow(headers, row);
          
          // Check if product exists (update) or create new
          final existingProductId = productData['id'];
          if (existingProductId != null && existingProductId.toString().isNotEmpty) {
            // Update existing product
            await _updateProductFromCSV(existingProductId.toString(), productData);
            result.updated++;
          } else {
            // Create new product
            await _createProductFromCSV(productData);
            result.created++;
          }
          
        } catch (e) {
          result.errors.add(BulkOperationError(
            row: i + 2, // +2 because of header and 0-based indexing
            message: 'Error processing row: $e',
            data: row.join(','),
          ));
          result.failed++;
        }
      }

      logger.i('Import completed: ${result.created} created, ${result.updated} updated, ${result.failed} failed');
      return result;
      
    } catch (e) {
      logger.e('Error importing products from CSV: $e');
      throw Exception('Import failed: $e');
    }
  }

  /// Bulk update product properties
  Future<BulkOperationResult> bulkUpdateProducts(
    List<String> productIds,
    Map<String, dynamic> updates,
  ) async {
    try {
      final result = BulkOperationResult();
      
      for (final productId in productIds) {
        try {
          await _productManagementService.updateProduct(productId, updates);
          result.updated++;
        } catch (e) {
          result.errors.add(BulkOperationError(
            row: null,
            message: 'Failed to update product $productId: $e',
            data: productId,
          ));
          result.failed++;
        }
      }

      logger.i('Bulk update completed: ${result.updated} updated, ${result.failed} failed');
      return result;
      
    } catch (e) {
      logger.e('Error in bulk update: $e');
      rethrow;
    }
  }

  /// Bulk delete products
  Future<BulkOperationResult> bulkDeleteProducts(List<String> productIds) async {
    try {
      final result = BulkOperationResult();
      
      for (final productId in productIds) {
        try {
          await _productManagementService.deleteProduct(productId);
          result.deleted++;
        } catch (e) {
          result.errors.add(BulkOperationError(
            row: null,
            message: 'Failed to delete product $productId: $e',
            data: productId,
          ));
          result.failed++;
        }
      }

      logger.i('Bulk delete completed: ${result.deleted} deleted, ${result.failed} failed');
      return result;
      
    } catch (e) {
      logger.e('Error in bulk delete: $e');
      rethrow;
    }
  }

  /// Bulk update inventory levels
  Future<BulkOperationResult> bulkUpdateInventory(
    Map<String, int> productInventory, // productId -> new stock level
  ) async {
    try {
      final result = BulkOperationResult();
      
      for (final entry in productInventory.entries) {
        final productId = entry.key;
        final newStock = entry.value;
        
        try {
          await _productManagementService.updateProduct(productId, {
            'countInStock': newStock,
          });
          result.updated++;
        } catch (e) {
          result.errors.add(BulkOperationError(
            row: null,
            message: 'Failed to update inventory for product $productId: $e',
            data: '$productId -> $newStock',
          ));
          result.failed++;
        }
      }

      logger.i('Bulk inventory update completed: ${result.updated} updated, ${result.failed} failed');
      return result;
      
    } catch (e) {
      logger.e('Error in bulk inventory update: $e');
      rethrow;
    }
  }

  /// Bulk price updates with optional discount application
  Future<BulkOperationResult> bulkUpdatePrices(
    Map<String, double> productPrices, // productId -> new price
    {double? discountPercentage}
  ) async {
    try {
      final result = BulkOperationResult();
      
      for (final entry in productPrices.entries) {
        final productId = entry.key;
        final basePrice = entry.value;
        final finalPrice = discountPercentage != null 
            ? basePrice * (1 - discountPercentage / 100)
            : basePrice;
        
        try {
          final updates = <String, dynamic>{
            'price': finalPrice,
          };
          
          if (discountPercentage != null) {
            updates['discount'] = discountPercentage / 100;
          }
          
          await _productManagementService.updateProduct(productId, updates);
          result.updated++;
        } catch (e) {
          result.errors.add(BulkOperationError(
            row: null,
            message: 'Failed to update price for product $productId: $e',
            data: '$productId -> $finalPrice',
          ));
          result.failed++;
        }
      }

      logger.i('Bulk price update completed: ${result.updated} updated, ${result.failed} failed');
      return result;
      
    } catch (e) {
      logger.e('Error in bulk price update: $e');
      rethrow;
    }
  }

  /// Bulk category reassignment
  Future<BulkOperationResult> bulkUpdateCategories(
    Map<String, String> productCategories, // productId -> new category
  ) async {
    try {
      final result = BulkOperationResult();
      
      for (final entry in productCategories.entries) {
        final productId = entry.key;
        final newCategory = entry.value;
        
        try {
          await _productManagementService.updateProduct(productId, {
            'category': newCategory,
          });
          result.updated++;
        } catch (e) {
          result.errors.add(BulkOperationError(
            row: null,
            message: 'Failed to update category for product $productId: $e',
            data: '$productId -> $newCategory',
          ));
          result.failed++;
        }
      }

      logger.i('Bulk category update completed: ${result.updated} updated, ${result.failed} failed');
      return result;
      
    } catch (e) {
      logger.e('Error in bulk category update: $e');
      rethrow;
    }
  }

  /// Generate a CSV template for product import
  String generateCSVTemplate() {
    final headers = [
      'ID', // Leave empty for new products
      'Name', // Required
      'Description',
      'Price', // Required
      'Category', // Required
      'Brand', // Required
      'Section',
      'Colors', // Separate multiple with semicolon
      'Sizes', // Separate multiple with semicolon
      'Stock Count',
      'Material',
      'Style',
      'Tags', // Separate multiple with semicolon
      'Occasions', // Separate multiple with semicolon
      'Discount', // Decimal (0.1 for 10%)
      'SKU',
      'Status', // pending, approved, rejected
      'Images', // URLs separated by semicolon
    ];

    final sampleRows = [
      [
        '', // Empty ID for new product
        'Sample T-Shirt',
        'Comfortable cotton t-shirt',
        '29.99',
        'Clothing',
        'Sample Brand',
        'Tops',
        'Red;Blue;Green',
        'S;M;L;XL',
        '100',
        'Cotton',
        'Casual',
        'comfortable;cotton;casual',
        'everyday;weekend',
        '0.1', // 10% discount
        'SKU001',
        'pending',
        'https://example.com/image1.jpg;https://example.com/image2.jpg',
      ],
    ];

    final allRows = [headers, ...sampleRows];
    return const ListToCsvConverter().convert(allRows);
  }

  /// Validate CSV data before import
  Future<CSVValidationResult> validateCSVData(String csvData) async {
    try {
      final result = CSVValidationResult();
      final rows = const CsvToListConverter().convert(csvData);
      
      if (rows.isEmpty) {
        result.errors.add('CSV file is empty');
        return result;
      }

      final headers = rows.first.map((e) => e.toString()).toList();
      final dataRows = rows.skip(1);
      
      // Check required headers
      final requiredHeaders = ['Name', 'Price', 'Category', 'Brand'];
      for (final required in requiredHeaders) {
        if (!headers.contains(required)) {
          result.errors.add('Missing required column: $required');
        }
      }

      if (result.errors.isNotEmpty) {
        return result;
      }

      // Validate each row
      for (int i = 0; i < dataRows.length; i++) {
        final row = dataRows.elementAt(i);
        final rowErrors = _validateCSVRow(headers, row, i + 2);
        result.rowErrors.addAll(rowErrors);
        
        if (rowErrors.isEmpty) {
          result.validRows++;
        } else {
          result.invalidRows++;
        }
      }

      result.totalRows = dataRows.length;
      result.isValid = result.errors.isEmpty && result.invalidRows == 0;
      
      return result;
      
    } catch (e) {
      logger.e('Error validating CSV: $e');
      final result = CSVValidationResult();
      result.errors.add('Failed to parse CSV: $e');
      return result;
    }
  }

  /// Private helper methods

  Future<List<Product>> _getProductsForExport({
    List<String>? productIds,
    String? category,
    bool includeOutOfStock = true,
  }) async {
    // This would typically use ProductService with filters
    // For now, returning a placeholder implementation
    throw UnimplementedError('Export functionality needs ProductService integration');
  }

  Map<String, dynamic> _parseCSVRow(List<String> headers, List<dynamic> row) {
    final data = <String, dynamic>{};
    
    for (int i = 0; i < headers.length && i < row.length; i++) {
      final header = headers[i];
      final value = row[i]?.toString() ?? '';
      
      switch (header.toLowerCase()) {
        case 'id':
          data['id'] = value.isNotEmpty ? value : null;
          break;
        case 'name':
          data['name'] = value;
          break;
        case 'description':
          data['description'] = value;
          break;
        case 'price':
          data['price'] = double.tryParse(value) ?? 0.0;
          break;
        case 'category':
          data['category'] = value;
          break;
        case 'brand':
          data['brand'] = value;
          break;
        case 'section':
          data['section'] = value;
          break;
        case 'colors':
          data['color'] = value.split(';').where((s) => s.isNotEmpty).toList();
          break;
        case 'sizes':
          data['size'] = value.split(';').where((s) => s.isNotEmpty).toList();
          break;
        case 'stock count':
          data['countInStock'] = int.tryParse(value) ?? 0;
          break;
        case 'material':
          data['material'] = value;
          break;
        case 'style':
          data['style'] = value;
          break;
        case 'tags':
          data['tags'] = value.split(';').where((s) => s.isNotEmpty).toList();
          break;
        case 'occasions':
          data['occasion'] = value.split(';').where((s) => s.isNotEmpty).toList();
          break;
        case 'discount':
          data['discount'] = double.tryParse(value);
          break;
        case 'sku':
          data['sku'] = value.isNotEmpty ? value : null;
          break;
        case 'status':
          data['status'] = value.isNotEmpty ? value : 'pending';
          break;
        case 'images':
          data['images'] = value.split(';').where((s) => s.isNotEmpty).toList();
          break;
      }
    }
    
    return data;
  }

  Future<void> _createProductFromCSV(Map<String, dynamic> productData) async {
    await _productManagementService.addProduct(productData);
  }

  Future<void> _updateProductFromCSV(String productId, Map<String, dynamic> productData) async {
    // Remove the ID from the update data
    productData.remove('id');
    await _productManagementService.updateProduct(productId, productData);
  }

  List<CSVRowError> _validateCSVRow(List<String> headers, List<dynamic> row, int rowNumber) {
    final errors = <CSVRowError>[];
    final data = <String, dynamic>{};
    
    // Parse row data
    for (int i = 0; i < headers.length && i < row.length; i++) {
      data[headers[i].toLowerCase()] = row[i]?.toString() ?? '';
    }
    
    // Validate required fields
    if (data['name']?.toString().isEmpty ?? true) {
      errors.add(CSVRowError(rowNumber, 'name', 'Name is required'));
    }
    
    if (data['category']?.toString().isEmpty ?? true) {
      errors.add(CSVRowError(rowNumber, 'category', 'Category is required'));
    }
    
    if (data['brand']?.toString().isEmpty ?? true) {
      errors.add(CSVRowError(rowNumber, 'brand', 'Brand is required'));
    }
    
    // Validate price
    final priceStr = data['price']?.toString() ?? '';
    final price = double.tryParse(priceStr);
    if (price == null || price <= 0) {
      errors.add(CSVRowError(rowNumber, 'price', 'Price must be a valid positive number'));
    }
    
    // Validate stock count
    final stockStr = data['stock count']?.toString() ?? '';
    if (stockStr.isNotEmpty) {
      final stock = int.tryParse(stockStr);
      if (stock == null || stock < 0) {
        errors.add(CSVRowError(rowNumber, 'stock count', 'Stock count must be a non-negative integer'));
      }
    }
    
    // Validate discount
    final discountStr = data['discount']?.toString() ?? '';
    if (discountStr.isNotEmpty) {
      final discount = double.tryParse(discountStr);
      if (discount == null || discount < 0 || discount > 1) {
        errors.add(CSVRowError(rowNumber, 'discount', 'Discount must be a decimal between 0 and 1'));
      }
    }
    
    // Validate status
    final status = data['status']?.toString().toLowerCase() ?? '';
    if (status.isNotEmpty && !['pending', 'approved', 'rejected', 'active'].contains(status)) {
      errors.add(CSVRowError(rowNumber, 'status', 'Status must be one of: pending, approved, rejected, active'));
    }
    
    return errors;
  }
}

/// Result of bulk operations
class BulkOperationResult {
  int created = 0;
  int updated = 0;
  int deleted = 0;
  int failed = 0;
  List<BulkOperationError> errors = [];

  bool get hasErrors => errors.isNotEmpty;
  int get totalProcessed => created + updated + deleted + failed;
  double get successRate => totalProcessed > 0 ? (totalProcessed - failed) / totalProcessed : 0.0;

  Map<String, dynamic> toJson() {
    return {
      'created': created,
      'updated': updated,
      'deleted': deleted,
      'failed': failed,
      'errors': errors.map((e) => e.toJson()).toList(),
      'totalProcessed': totalProcessed,
      'successRate': successRate,
    };
  }
}

/// Error during bulk operation
class BulkOperationError {
  final int? row;
  final String message;
  final String data;

  BulkOperationError({
    this.row,
    required this.message,
    required this.data,
  });

  Map<String, dynamic> toJson() {
    return {
      'row': row,
      'message': message,
      'data': data,
    };
  }
}

/// Result of CSV validation
class CSVValidationResult {
  bool isValid = false;
  int totalRows = 0;
  int validRows = 0;
  int invalidRows = 0;
  List<String> errors = [];
  List<CSVRowError> rowErrors = [];

  Map<String, dynamic> toJson() {
    return {
      'isValid': isValid,
      'totalRows': totalRows,
      'validRows': validRows,
      'invalidRows': invalidRows,
      'errors': errors,
      'rowErrors': rowErrors.map((e) => e.toJson()).toList(),
    };
  }
}

/// Error in specific CSV row
class CSVRowError {
  final int row;
  final String field;
  final String message;

  CSVRowError(this.row, this.field, this.message);

  Map<String, dynamic> toJson() {
    return {
      'row': row,
      'field': field,
      'message': message,
    };
  }
}