import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/presentation/providers/product_management_provider.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/products/utils/product_filter.dart';
import 'package:zemen/features/products/utils/product_notification_helper.dart'; // Added for notifications
import 'package:zemen/core/utils/app_logger.dart';

final logger = AppLogger.getModuleLogger('ManageProducts');

class ManageProductsScreen extends ConsumerStatefulWidget {
  const ManageProductsScreen({super.key});

  @override
  ConsumerState<ManageProductsScreen> createState() =>
      _ManageProductsScreenState();
}

class _ManageProductsScreenState extends ConsumerState<ManageProductsScreen> {
  bool _isLoading = false;
  List<Product> _products = [];
  List<Product> _allProducts = []; // Store all products for statistics
  String? _error;
  String _selectedStatus = 'all'; // Default to showing all products
  final ProductService _productService = ProductService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Clear cache and load fresh products when screen initializes
      _productService.clearCache().then((_) => _loadProducts());
    });
  }

  /// Map server status to our expected status
  String _mapServerStatus(String serverStatus) {
    switch (serverStatus.toLowerCase()) {
      case 'active':
        return 'approved';
      case 'pending':
        return 'pending';
      case 'rejected':
        return 'rejected';
      case 'approved':
        return 'approved';
      default:
        return 'pending'; // Default to pending for unknown statuses
    }
  }

  Future<void> _loadProducts() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final authState = ref.read(authServiceProvider);
      final user = authState.user;

      logger.i(
        'Loading products for user: ${user?.id}, isAdmin: ${user?.isAdmin}, isSeller: ${user?.isSeller}',
      );

      // Create a filter for products
      final filter = ProductFilter();

      // Apply role-specific filters
      if (user != null) {
        if (user.isSeller && !user.isAdmin) {
          // Sellers can only see their own products
          filter.sellerId = user.id;
          logger.i('Setting seller filter to: ${user.id}');
        }
        // For admins, don't apply status filter here - get all products first
        logger.i('User is admin: ${user.isAdmin}, will see all products');
      }

      logger.i('Filter parameters: ${filter.toQueryParameters()}');

      // Force refresh without cache to get the latest products
      final result = await _productService.fetchProducts(
        filter: filter,
        limit: 100,
        useCache: false,
      );

      logger.i('API result keys: ${result.keys.toList()}');
      logger.i(
        'Total products received: ${(result['products'] as List<dynamic>?)?.length ?? 0}',
      );

      if (mounted) {
        setState(() {
          List<Product> allProducts =
              (result['products'] as List<dynamic>?)
                  ?.map((item) => Product.fromJson(item))
                  .toList() ??
              [];

          logger.i('Parsed ${allProducts.length} products');

          // Log status information for debugging
          for (final product in allProducts.take(5)) {
            // Log first 5 products for debugging
            logger.i(
              'Product: ${product.name}, Status: ${product.status}, Mapped: ${_mapServerStatus(product.status)}',
            );
          }

          // Store all products for statistics
          _allProducts = allProducts;

          // Apply status filtering for display
          if (_selectedStatus != 'all') {
            _products = allProducts.where((product) {
              // Map server status to our expected status
              String mappedStatus = _mapServerStatus(product.status);
              return mappedStatus == _selectedStatus;
            }).toList();
            logger.i(
              'Filtered to ${_products.length} products with status: $_selectedStatus',
            );
          } else {
            _products = allProducts;
            logger.i('Showing all ${_products.length} products');
          }

          // Update the provider with loaded products
          final notifier = ref.read(productManagementProvider.notifier);
          notifier.loadProducts(allProducts);

          _isLoading = false;
        });
      }
    } catch (e) {
      logger.e('Error loading products: $e');
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _deleteProduct(String productId) async {
    try {
      setState(() {
        _isLoading = true;
      });

      final notifier = ref.read(productManagementProvider.notifier);
      final success = await notifier.deleteProduct(productId);

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Product deleted successfully'),
            backgroundColor: Colors.green,
          ),
        );

        // Reload the products list
        await _loadProducts();
      }
    } catch (e) {
      logger.e('Error deleting product: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting product: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Add product approval/rejection UI controls for admins
  Widget _buildAdminControls(Product product) {
    final user = ref.read(authServiceProvider).user;
    final mappedStatus = _mapServerStatus(product.status);

    // Only show admin controls if:
    // 1. User is admin
    // 2. Product mapped status is pending
    if (user?.isAdmin != true || mappedStatus != 'pending') {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8.0, bottom: 8.0),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.check_circle_outline, color: Colors.green),
              label: const Text('Approve'),
              onPressed: _isLoading ? null : () => _approveProduct(product.id),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.green,
                side: const BorderSide(color: Colors.green),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.cancel_outlined, color: Colors.red),
              label: const Text('Reject'),
              onPressed: _isLoading
                  ? null
                  : () => _showRejectDialog(product.id),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,
                side: const BorderSide(color: Colors.red),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _approveProduct(String productId) async {
    try {
      logger.i('Attempting to approve product: $productId');
      setState(() {
        _isLoading = true;
      });

      // Use the provider instead of calling service directly
      final notifier = ref.read(productManagementProvider.notifier);
      final updatedProduct = await notifier.updateProductStatus(
        productId,
        'approved',
      );

      if (updatedProduct != null) {
        logger.i('Product approved successfully: ${updatedProduct.id}');

        // Show local notification for the product approval
        await ProductNotificationHelper.showProductApprovedNotification(
          updatedProduct,
        );

        if (mounted) {
          // Update the local products list immediately
          setState(() {
            final index = _products.indexWhere((p) => p.id == productId);
            if (index != -1) {
              _products[index] = updatedProduct;
            }
          });

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Product approved successfully'),
              backgroundColor: Colors.green,
            ),
          );

          // Reload products to ensure consistency
          await _loadProducts();
        }
      } else {
        throw Exception('Failed to approve product');
      }
    } catch (e) {
      logger.e('Error approving product: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error approving product: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _showRejectDialog(String productId) async {
    final TextEditingController reasonController = TextEditingController();

    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Product'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Please provide a reason for rejection:'),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Reason',
                hintText: 'Enter rejection reason',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () {
              if (reasonController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please provide a reason for rejection'),
                  ),
                );
                return;
              }

              Navigator.pop(context);
              _rejectProduct(productId, reasonController.text.trim());
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('REJECT'),
          ),
        ],
      ),
    );
  }

  Future<void> _rejectProduct(String productId, String reason) async {
    try {
      logger.i('Attempting to reject product: $productId with reason: $reason');
      setState(() {
        _isLoading = true;
      });

      // Use the provider instead of calling service directly
      final notifier = ref.read(productManagementProvider.notifier);
      final updatedProduct = await notifier.updateProductStatus(
        productId,
        'rejected',
        reason,
      );

      if (updatedProduct != null) {
        logger.i('Product rejected successfully: ${updatedProduct.id}');

        // Show local notification for the product rejection
        await ProductNotificationHelper.showProductRejectedNotification(
          updatedProduct,
        );

        if (mounted) {
          // Update the local products list immediately
          setState(() {
            final index = _products.indexWhere((p) => p.id == productId);
            if (index != -1) {
              _products[index] = updatedProduct;
            }
          });

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Product rejected'),
              backgroundColor: Colors.orange,
            ),
          );

          // Reload products to ensure consistency
          await _loadProducts();
        }
      } else {
        throw Exception('Failed to reject product');
      }
    } catch (e) {
      logger.e('Error rejecting product: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error rejecting product: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authServiceProvider);
    final user = authState.user;

    // Check if user is admin or seller
    if (user == null || !(user.isAdmin || user.isSeller)) {
      return const Scaffold(
        body: Center(
          child: Text('You do not have permission to access this page'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Products'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadProducts,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              if (ref.read(authServiceProvider).user?.isAdmin == true)
                _buildStatusFilter(),
              Expanded(child: _buildBody()),
            ],
          ),
          // Loading overlay
          if (_isLoading && _products.isNotEmpty)
            Container(
              color: Colors.black.withValues(alpha: 0.3),
              child: const Center(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(20.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Processing...'),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: _buildAddButton(),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _products.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text('Error: $_error', style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadProducts,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_products.isEmpty) {
      final isFiltered = _selectedStatus != 'all';

      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.inventory_2_outlined,
              size: 48,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            Text(
              isFiltered
                  ? 'No $_selectedStatus products found'
                  : 'No products found',
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            if (!isFiltered)
              ElevatedButton(
                onPressed: () {
                  context.pushNamed('addProduct');
                },
                child: const Text('Add Your First Product'),
              )
            else
              OutlinedButton(
                onPressed: () {
                  setState(() {
                    _selectedStatus = 'all';
                  });
                  _loadProducts();
                },
                child: const Text('Show All Products'),
              ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadProducts,
      child: ListView.builder(
        itemCount: _products.length,
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        itemBuilder: (context, index) {
          final product = _products[index];
          return _buildProductCard(product);
        },
      ),
    );
  }

  Widget _buildProductCard(Product product) {
    final authState = ref.read(authServiceProvider);
    final user = authState.user;
    final isAdmin = user?.isAdmin == true;
    final isSeller = user?.isSeller == true;
    final isProductOwner = isSeller && user?.id == product.sellerId;

    // Determine if the user can edit this product
    final canEdit = isAdmin || isProductOwner;

    // Use mapped status for display
    final mappedStatus = _mapServerStatus(product.status);

    // Determine status color based on mapped status
    Color statusColor;
    switch (mappedStatus) {
      case 'approved':
        statusColor = Colors.green;
        break;
      case 'rejected':
        statusColor = Colors.red;
        break;
      case 'pending':
      default:
        statusColor = Colors.orange;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: canEdit
            ? () {
                context.pushNamed(
                  'editProduct',
                  pathParameters: {'id': product.id},
                );
              }
            : null,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status indicator
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.2),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    mappedStatus.toUpperCase(),
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            // Product image
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12),
              ),
              child: product.images.isNotEmpty
                  ? Image.network(
                      product.images.first,
                      height: 200,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          height: 200,
                          color: Colors.grey[200],
                          child: const Center(
                            child: Icon(Icons.image_not_supported, size: 50),
                          ),
                        );
                      },
                    )
                  : Container(
                      height: 200,
                      color: Colors.grey[200],
                      child: const Center(child: Icon(Icons.image, size: 50)),
                    ),
            ),
            // Product details
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          product.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '\$${product.price.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Brand: ${product.brand}',
                    style: TextStyle(color: Colors.grey[600], fontSize: 14),
                  ),
                  Text(
                    'Category: ${product.category}',
                    style: TextStyle(color: Colors.grey[600], fontSize: 14),
                  ),
                  if (product.section.isNotEmpty)
                    Text(
                      'Section: ${product.section}',
                      style: TextStyle(color: Colors.grey[600], fontSize: 14),
                    ),
                  if (product.material.isNotEmpty)
                    Text(
                      'Material: ${product.material}',
                      style: TextStyle(color: Colors.grey[600], fontSize: 14),
                    ),
                  Text(
                    'In Stock: ${product.countInStock}',
                    style: TextStyle(
                      color: product.countInStock > 0
                          ? Colors.green
                          : Colors.red,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (product.colors.isNotEmpty)
                    Text(
                      'Colors: ${product.colors.join(", ")}',
                      style: TextStyle(color: Colors.grey[600], fontSize: 14),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  if (product.sizes.isNotEmpty)
                    Text(
                      'Sizes: ${product.sizes.join(", ")}',
                      style: TextStyle(color: Colors.grey[600], fontSize: 14),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  if (product.sku != null && product.sku!.isNotEmpty)
                    Text(
                      'SKU: ${product.sku}',
                      style: TextStyle(color: Colors.grey[600], fontSize: 14),
                    ),
                  const SizedBox(height: 16),
                  // Status message for rejected products
                  if (mappedStatus == 'rejected' &&
                      product.rejectionReason != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Rejection reason:',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.red,
                            ),
                          ),
                          Text(
                            product.rejectionReason!,
                            style: TextStyle(color: Colors.red.shade800),
                          ),
                        ],
                      ),
                    ),
                  if (mappedStatus == 'rejected' &&
                      product.rejectionReason != null)
                    const SizedBox(height: 16),
                  // Admin controls for approval/rejection (only for pending products)
                  if (mappedStatus == 'pending') _buildAdminControls(product),
                  // Edit/Delete controls for non-pending products
                  if ((isProductOwner || isAdmin) && mappedStatus != 'pending')
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.edit),
                            label: const Text('Edit'),
                            onPressed: () {
                              context.pushNamed(
                                'editProduct',
                                pathParameters: {'id': product.id},
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextButton.icon(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            label: const Text(
                              'Delete',
                              style: TextStyle(color: Colors.red),
                            ),
                            onPressed: () {
                              _showDeleteConfirmation(product);
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.red,
                            ),
                          ),
                        ),
                      ],
                    ),
                  // View only controls for approved/rejected products by non-owners
                  if (!canEdit &&
                      (mappedStatus == 'approved' ||
                          mappedStatus == 'rejected'))
                    OutlinedButton.icon(
                      icon: const Icon(Icons.visibility),
                      label: const Text('View Details'),
                      onPressed: () {
                        // You can add a view-only product details page here
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('View details feature coming soon'),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmation(Product product) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Confirm Deletion'),
          content: Text('Are you sure you want to delete "${product.name}"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('CANCEL'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _deleteProduct(product.id);
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('DELETE'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatusFilter() {
    // Calculate counts for each status using mapped status
    final allCount = _allProducts.length;
    final pendingCount = _allProducts
        .where((p) => _mapServerStatus(p.status) == 'pending')
        .length;
    final approvedCount = _allProducts
        .where((p) => _mapServerStatus(p.status) == 'approved')
        .length;
    final rejectedCount = _allProducts
        .where((p) => _mapServerStatus(p.status) == 'rejected')
        .length;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildFilterChip('All', 'all', allCount),
            const SizedBox(width: 8),
            _buildFilterChip('Pending', 'pending', pendingCount),
            const SizedBox(width: 8),
            _buildFilterChip('Approved', 'approved', approvedCount),
            const SizedBox(width: 8),
            _buildFilterChip('Rejected', 'rejected', rejectedCount),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String status, int count) {
    final isSelected = _selectedStatus == status;

    return FilterChip(
      selected: isSelected,
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(label)),
          const SizedBox(width: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            decoration: BoxDecoration(
              color: isSelected
                  ? Theme.of(context).colorScheme.primary
                  : Colors.grey.shade600,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              count.toString(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      selectedColor: Theme.of(
        context,
      ).colorScheme.primary.withValues(alpha: 0.2),
      checkmarkColor: Theme.of(context).colorScheme.primary,
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _selectedStatus = status;
          });
          _loadProducts();
        }
      },
    );
  }

  Widget _buildAddButton() {
    final authState = ref.read(authServiceProvider);
    final user = authState.user;
    // Only show add button to sellers and admins
    if (user?.isSeller == true || user?.isAdmin == true) {
      return FloatingActionButton(
        onPressed: () {
          context.pushNamed('addProduct');
        },
        tooltip: 'Add Product',
        child: const Icon(Icons.add),
      );
    }

    return const SizedBox.shrink(); // No button for other roles
  }
}
