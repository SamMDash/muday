import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/presentation/providers/product_management_provider.dart';
import 'package:zemen/features/products/presentation/providers/product_provider.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/products/utils/product_filter.dart';
import 'package:zemen/features/products/utils/product_notification_helper.dart'; // Added for notifications
import 'package:zemen/core/utils/app_logger.dart';
import 'package:zemen/shared/widgets/price_display.dart';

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
  List<Product> _allProducts = []; // Keep full list for searching/filtering
  // Store all products for statistics
  String? _error;
  String _selectedStatus = 'all'; // Default to showing all products
  String _searchQuery = '';
  final ProductService _productService = ProductService();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProducts();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Map server status to our expected status
  String _mapServerStatus(String serverStatus) {
    switch (serverStatus.toLowerCase()) {
      case 'active':
      case 'approved':
        return 'approved';
      case 'pending':
        return 'pending';
      case 'rejected':
        return 'rejected';
      case 'inactive':
        return 'inactive';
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
                  ?.map((item) {
                    if (item is Product) return item;
                    return Product.fromJson(Map<String, dynamic>.from(item as Map));
                  })
                  .toList() ??
              [];

          // Store a master copy for local filtering/search
          _allProducts = allProducts;

          // Apply status/search filtering for display
          _products = _applyFilters();

          logger.i('Applied filters; displaying ${_products.length} products');

          logger.i('Parsed ${allProducts.length} products');

          // Log status information for debugging
          for (final product in _allProducts.take(5)) {
            // Log first 5 products for debugging
            logger.i(
              'Product: ${product.name}, Status: ${product.status}, Mapped: ${_mapServerStatus(product.status)}',
            );
          }

          // Update the provider with loaded products
          final notifier = ref.read(productManagementProvider.notifier);
          notifier.loadProducts(_allProducts);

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
        setState(() {
          _products.removeWhere((p) => p.id == productId);
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Product deleted successfully'),
            backgroundColor: Colors.green,
          ),
        );
      } else if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to delete product'),
            backgroundColor: Colors.red,
          ),
        );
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

          // Refresh the main product provider to update home screen - bypass cache to get fresh data
          await ref.read(productProvider.notifier).fetchProducts(useCache: false);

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
      builder:
          (context) => AlertDialog(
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

          // Refresh the main product provider to update home screen - bypass cache to get fresh data
          await ref.read(productProvider.notifier).fetchProducts(useCache: false);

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

  List<Product> _applyFilters() {
    // Start from the master list
    List<Product> filtered = List<Product>.from(_allProducts);

    // Status filter
    if (_selectedStatus != 'all') {
      filtered = filtered.where((product) {
        return _mapServerStatus(product.status) == _selectedStatus;
      }).toList();
    }

    // Search filter (matches name or description)
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      filtered = filtered.where((product) {
        final name = product.name.toLowerCase();
        final desc = product.description.toLowerCase();
        return name.contains(q) || desc.contains(q);
      }).toList();
    }

    return filtered;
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
              // Sticky toolbar: search, filter, analytics summary
              Material(
                elevation: 2,
                color: Theme.of(context).scaffoldBackgroundColor,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      // Search field
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: 'Search products...',
                            prefixIcon: const Icon(Icons.search),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            fillColor: Theme.of(context).colorScheme.surface.withValues(alpha: 0.12),
                            contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                          ),
                          onChanged: (value) {
                            setState(() {
                              _searchQuery = value.trim();
                              _products = _applyFilters();
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Status filter dropdown
                      DropdownButton<String>(
                        value: _selectedStatus,
                        borderRadius: BorderRadius.circular(12),
                        underline: const SizedBox.shrink(),
                        items: const [
                          DropdownMenuItem(value: 'all', child: Text('All')),
                          DropdownMenuItem(value: 'pending', child: Text('Pending')),
                          DropdownMenuItem(value: 'approved', child: Text('Approved')),
                          DropdownMenuItem(value: 'rejected', child: Text('Rejected')),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              _selectedStatus = value;
                            });
                            _loadProducts();
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
              _buildAnalyticsSummary(),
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
    // Modern grid layout, analytics summary is now filter control
    return RefreshIndicator(
      onRefresh: _loadProducts,
      child: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount:
              MediaQuery.of(context).size.width > 900
                  ? 4
                  : MediaQuery.of(context).size.width > 600
                  ? 3
                  : 2,
          childAspectRatio:
              0.6, // Reduced to match product grid for consistent card heights
          crossAxisSpacing: 20,
          mainAxisSpacing: 20,
        ),
        itemCount: _products.length,
        itemBuilder: (context, index) {
          final product = _products[index];
          return _buildProductCardModern(product);
        },
      ),
    );
  }

  Widget _buildAnalyticsSummary() {
    final allCount = _products.length;
    final pendingCount =
        _products.where((p) => _mapServerStatus(p.status) == 'pending').length;
    final approvedCount =
        _products.where((p) => _mapServerStatus(p.status) == 'approved').length;
    final rejectedCount =
        _products.where((p) => _mapServerStatus(p.status) == 'rejected').length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.7),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildSummaryItemClickable(
                'All',
                'all',
                allCount,
                Colors.grey.shade800,
              ),
              _buildSummaryItemClickable(
                'Pending',
                'pending',
                pendingCount,
                Colors.orange,
              ),
              _buildSummaryItemClickable(
                'Approved',
                'approved',
                approvedCount,
                Colors.green,
              ),
              _buildSummaryItemClickable(
                'Rejected',
                'rejected',
                rejectedCount,
                Colors.red,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryItemClickable(
    String label,
    String status,
    int count,
    Color color,
  ) {
    final isSelected = _selectedStatus == status;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedStatus = status;
        });
        _loadProducts();
      },
      child: Container(
        decoration: BoxDecoration(
          color:
              isSelected ? color.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: isSelected ? Border.all(color: color, width: 2) : null,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          children: [
            Text(
              count.toString(),
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(label, style: TextStyle(fontSize: 12, color: color)),
          ],
        ),
      ),
    );
  }

  Widget _buildProductCardModern(Product product) {
    final authState = ref.read(authServiceProvider);
    final user = authState.user;
    final isAdmin = user?.isAdmin == true;
    final isSeller = user?.isSeller == true;
    final isProductOwner = isSeller && user?.id == product.sellerId;
    final canEdit = isAdmin || isProductOwner;
    final mappedStatus = _mapServerStatus(product.status);
    Color statusColor;
    IconData statusIcon;
    switch (mappedStatus) {
      case 'approved':
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        break;
      case 'rejected':
        statusColor = Colors.red;
        statusIcon = Icons.cancel;
        break;
      case 'pending':
      default:
        statusColor = Colors.orange;
        statusIcon = Icons.hourglass_top;
    }
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: [
            Theme.of(context).colorScheme.surface.withValues(alpha: 0.85),
            Theme.of(context).colorScheme.primary.withValues(alpha: 0.07),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
        border: Border.all(color: statusColor.withValues(alpha: 0.18), width: 1.2),
        backgroundBlendMode: BlendMode.overlay,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap:
              canEdit
                  ? () {
                    context.pushNamed(
                      'editProduct',
                      pathParameters: {'id': product.id},
                    );
                  }
                  : null,
          child: Padding(
            padding: const EdgeInsets.all(18.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Tooltip(
                        message: product.name,
                        child: Text(
                          product.name,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                            color: Theme.of(context).colorScheme.onSurface,
                            letterSpacing: 0.2,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(statusIcon, color: statusColor, size: 16),
                          const SizedBox(width: 4),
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
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: AspectRatio(
                    aspectRatio: 1.4,
                    child:
                        product.images.isNotEmpty
                            ? Image.network(
                              product.images.first,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              errorBuilder:
                                  (context, error, stackTrace) =>
                                      const Icon(Icons.broken_image, size: 48),
                            )
                            : Container(
                              color: Colors.grey.shade200,
                              child: const Center(
                                child: Icon(Icons.image, size: 48),
                              ),
                            ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  product.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.85),
                  ),
                ),
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    PriceDisplay(
                      product.price,
                      sourceCurrency: product.currency,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    if (canEdit) _buildProductActionsModern(product),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProductActionsModern(Product product) {
    final mappedStatus = _mapServerStatus(product.status);
    final isMobile = MediaQuery.of(context).size.width < 600;
    final authState = ref.read(authServiceProvider);
    final isAdmin = authState.user?.isAdmin == true;
    final List<Widget> primaryActions = [
      IconButton(
        icon: const Icon(Icons.edit, size: 20),
        tooltip: 'Edit',
        onPressed: () {
          context.pushNamed(
            'editProduct',
            pathParameters: {'id': product.id},
          );
        },
      ),
      IconButton(
        icon: const Icon(Icons.delete, size: 20),
        tooltip: 'Delete',
        onPressed: () => _showDeleteConfirmation(product),
      ),
    ];
    final List<PopupMenuEntry<String>> menuItems = [
      if (isAdmin && mappedStatus == 'pending')
        PopupMenuItem(
          value: 'approve',
          child: Row(children: const [Icon(Icons.check_circle, color: Colors.green, size: 18), SizedBox(width: 8), Text('Approve')]),
        ),
      if (isAdmin && mappedStatus == 'pending')
        PopupMenuItem(
          value: 'reject',
          child: Row(children: const [Icon(Icons.cancel, color: Colors.red, size: 18), SizedBox(width: 8), Text('Reject')]),
        ),
    ];
    if (isMobile) {
      // On mobile, collapse all actions into a popup menu
      return PopupMenuButton<String>(
        icon: const Icon(Icons.more_vert),
        tooltip: 'Actions',
        onSelected: (value) {
          if (value == 'edit') {
            context.pushNamed('editProduct', pathParameters: {'id': product.id});
          } else if (value == 'delete') {
            _showDeleteConfirmation(product);
          } else if (value == 'approve' && isAdmin) {
            _approveProduct(product.id);
          } else if (value == 'reject' && isAdmin) {
            _showRejectDialog(product.id);
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem(
            value: 'edit',
            child: Row(children: const [Icon(Icons.edit, size: 18), SizedBox(width: 8), Text('Edit')]),
          ),
          PopupMenuItem(
            value: 'delete',
            child: Row(children: const [Icon(Icons.delete, size: 18), SizedBox(width: 8), Text('Delete')]),
          ),
          ...menuItems,
        ],
      );
    } else {
      // On desktop/tablet, show primary actions as icons, secondary in menu
      return Row(
        children: [
          ...primaryActions,
          if (isAdmin && mappedStatus == 'pending')
            IconButton(
              icon: const Icon(Icons.check_circle, color: Colors.green, size: 20),
              tooltip: 'Approve',
              onPressed: () => _approveProduct(product.id),
            ),
          if (isAdmin && mappedStatus == 'pending')
            IconButton(
              icon: const Icon(Icons.cancel, color: Colors.red, size: 20),
              tooltip: 'Reject',
              onPressed: () => _showRejectDialog(product.id),
            ),
        ],
      );
    }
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
