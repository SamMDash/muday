import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/presentation/providers/product_management_provider.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/products/utils/product_filter.dart';
import 'package:zemen/features/products/utils/product_notification_helper.dart'; // Added for notifications
import 'package:logger/logger.dart';

final logger = Logger();

class ManageProductsScreen extends ConsumerStatefulWidget {
  const ManageProductsScreen({super.key});

  @override
  ConsumerState<ManageProductsScreen> createState() => _ManageProductsScreenState();
}

class _ManageProductsScreenState extends ConsumerState<ManageProductsScreen> {
  bool _isLoading = false;
  List<Product> _products = [];
  String? _error;
  String _selectedStatus = 'all'; // Default to showing all products
  final ProductService _productService = ProductService();
  
  @override
  void initState() {
    super.initState();
    _loadProducts();
  }  Future<void> _loadProducts() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final authState = ref.read(authServiceProvider);
      final user = authState.user;
      
      // Create a filter for products
      final filter = ProductFilter();
      
      // Apply role-specific filters
      if (user != null) {
        if (user.isSeller && !user.isAdmin) {
          // Sellers can only see their own products
          filter.sellerId = user.id;
        } else if (user.isAdmin) {
          // Admins can see all products
          // Optionally filter by status if needed
          if (_selectedStatus != 'all') {
            filter.status = _selectedStatus;
          }
        }
      }
      
      final result = await _productService.fetchProducts(filter: filter, limit: 50);
      if (mounted) {
        setState(() {
          final productsList = (result['products'] as List<dynamic>?)
              ?.map((item) => Product.fromJson(item))
              .toList() ?? [];
          _products = productsList;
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
      final notifier = ref.read(productManagementProvider.notifier);
      final success = await notifier.deleteProduct(productId);
      
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Product deleted successfully')),
        );
        _loadProducts(); // Reload the products list
      }
    } catch (e) {
      logger.e('Error deleting product: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting product: $e')),
        );
      }
    }
  }

  // Add product approval/rejection UI controls for admins
  Widget _buildAdminControls(Product product) {
    if (ref.read(authServiceProvider).user?.isAdmin != true || product.status != 'pending') {
      return const SizedBox.shrink();
    }
    
    return Padding(
      padding: const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 16.0),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.check_circle_outline, color: Colors.green),
              label: const Text('Approve'),
              onPressed: () => _approveProduct(product.id),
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
              onPressed: () => _showRejectDialog(product.id),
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
      final updatedProduct = await _productService.updateProductStatus(productId, 'approved');
      
      // Show local notification for the product approval
      await ProductNotificationHelper.showProductApprovedNotification(updatedProduct);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Product approved successfully')),
        );
        _loadProducts();
      }
    } catch (e) {
      logger.e('Error approving product: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error approving product: $e')),
        );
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
                  const SnackBar(content: Text('Please provide a reason for rejection')),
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
      final updatedProduct = await _productService.updateProductStatus(productId, 'rejected', reason);
      
      // Show local notification for the product rejection
      await ProductNotificationHelper.showProductRejectedNotification(updatedProduct);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Product rejected')),
        );
        _loadProducts();
      }
    } catch (e) {
      logger.e('Error rejecting product: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error rejecting product: $e')),
        );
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
      body: Column(
        children: [
          if (ref.read(authServiceProvider).user?.isAdmin == true) ...[
            _buildStatusFilter(),
            _buildProductStats(),
          ],
          Expanded(child: _buildBody()),
        ],
      ),
      floatingActionButton: _buildAddButton(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text('Error: $_error', style: TextStyle(color: Colors.red)),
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
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.inventory_2_outlined, size: 48, color: Colors.grey),
            const SizedBox(height: 16),
            const Text('No products found', style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                context.pushNamed('addProduct');
              },
              child: const Text('Add Your First Product'),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: _products.length,
      padding: const EdgeInsets.all(16),
      itemBuilder: (context, index) {
        final product = _products[index];
        return _buildProductCard(product);
      },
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
    
    // Determine status color
    Color statusColor;
    switch (product.status) {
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
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: canEdit ? () {
          context.pushNamed('editProduct', pathParameters: {'id': product.id});
        } : null,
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
                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    product.status.toUpperCase(),
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  if (product.isFeatured)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.amber,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'FEATURED',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // Product image
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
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
                    child: const Center(
                      child: Icon(Icons.image, size: 50),
                    ),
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
                    'Category: ${product.category}',
                    style: TextStyle(
                      color: Colors.grey[600],
                    ),
                  ),
                  Text(
                    'In Stock: ${product.countInStock}',
                    style: TextStyle(
                      color: product.countInStock > 0 ? Colors.green : Colors.red,
                      fontWeight: FontWeight.w500,
                    ),
                  ),                  const SizedBox(height: 16),
                  // Status message for rejected products
                  if (product.status == 'rejected' && product.rejectionReason != null)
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
                            style: TextStyle(
                              color: Colors.red.shade800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (product.status == 'rejected' && product.rejectionReason != null)
                    const SizedBox(height: 16),
                  // Admin controls for approval/rejection
                  _buildAdminControls(product),
                  // Only show edit/delete to product owner or admin
                  if ((isProductOwner || isAdmin) && product.status != 'pending')
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.edit),
                            label: const Text('Edit'),
                            onPressed: () {
                              context.pushNamed('editProduct', pathParameters: {'id': product.id});
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextButton.icon(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            label: const Text('Delete', style: TextStyle(color: Colors.red)),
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
                ],
              ),
            ),
            _buildAdminControls(product),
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
              style: TextButton.styleFrom(
                foregroundColor: Colors.red,
              ),
              child: const Text('DELETE'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatusFilter() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildFilterChip('All', 'all'),
            const SizedBox(width: 8),
            _buildFilterChip('Pending', 'pending'),
            const SizedBox(width: 8),
            _buildFilterChip('Approved', 'approved'),
            const SizedBox(width: 8),
            _buildFilterChip('Rejected', 'rejected'),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String status) {
    final isSelected = _selectedStatus == status;
    
    return FilterChip(
      selected: isSelected,
      label: Text(label),
      selectedColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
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

  // Build product statistics panel for admin users
  Widget _buildProductStats() {
    // Count products by status
    final pendingCount = _products.where((p) => p.status == 'pending').length;
    final approvedCount = _products.where((p) => p.status == 'approved').length;
    final rejectedCount = _products.where((p) => p.status == 'rejected').length;
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Product Statistics',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem('Pending', pendingCount, Colors.orange),
                  _buildStatItem('Approved', approvedCount, Colors.green),
                  _buildStatItem('Rejected', rejectedCount, Colors.red),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildStatItem(String label, int count, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            count.toString(),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
