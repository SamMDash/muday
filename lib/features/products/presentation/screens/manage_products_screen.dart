import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/presentation/providers/product_management_provider.dart';
import 'package:zemen/features/products/presentation/providers/product_provider.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/products/utils/product_filter.dart';
import 'package:zemen/features/products/utils/product_notification_helper.dart';
import 'package:zemen/core/utils/app_logger.dart';
import 'package:zemen/shared/widgets/price_display.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/web/web_layout_utils.dart';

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
  List<Product> _allProducts = [];
  String? _error;
  String _selectedStatus = 'all';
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
        return 'pending';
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

      logger.i('Loading products for user: ${user?.id}, isAdmin: ${user?.isAdmin}, isSeller: ${user?.isSeller}');

      final filter = ProductFilter();

      if (user != null) {
        if (user.isSeller && !user.isAdmin) {
          filter.sellerId = user.id;
          logger.i('Setting seller filter to: ${user.id}');
        }
        logger.i('User is admin: ${user.isAdmin}, will see all products');
      }

      logger.i('Filter parameters: ${filter.toQueryParameters()}');

      final result = await _productService.fetchProducts(
        filter: filter,
        limit: 100,
        useCache: false,
      );

      logger.i('API result keys: ${result.keys.toList()}');
      logger.i('Total products received: ${(result['products'] as List<dynamic>?)?.length ?? 0}');

      if (mounted) {
        setState(() {
            final fetchedProducts =
              (result['products'] as List<dynamic>?)
                  ?.map((item) {
                    if (item is Product) return item;
                    return Product.fromJson(Map<String, dynamic>.from(item as Map));
                  })
                  .toList()
                  ?? [];
            final allProducts =
              user != null && user.isSeller && !user.isAdmin
                ? fetchedProducts
                  .where((product) => product.sellerId == user.id)
                  .toList()
                : fetchedProducts;

          _allProducts = allProducts;
          _products = _applyFilters();
          logger.i('Applied filters; displaying ${_products.length} products');
          logger.i('Parsed ${allProducts.length} products');

          for (final product in _allProducts.take(5)) {
            logger.i('Product: ${product.name}, Status: ${product.status}, Mapped: ${_mapServerStatus(product.status)}');
          }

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
          SnackBar(
            content: const Text('Product deleted successfully'),
            backgroundColor: AppDesignSystem.success,
            duration: const Duration(seconds: 3),
          ),
        );
      } else if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Failed to delete product'),
            backgroundColor: AppDesignSystem.error,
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
            backgroundColor: AppDesignSystem.error,
          ),
        );
      }
    }
  }

  Future<void> _approveProduct(String productId) async {
    try {
      logger.i('Attempting to approve product: $productId');
      setState(() {
        _isLoading = true;
      });

      final notifier = ref.read(productManagementProvider.notifier);
      final updatedProduct = await notifier.updateProductStatus(
        productId,
        'approved',
      );

      if (updatedProduct != null) {
        logger.i('Product approved successfully: ${updatedProduct.id}');
        await ProductNotificationHelper.showProductApprovedNotification(
          updatedProduct,
        );

        if (mounted) {
          setState(() {
            final index = _products.indexWhere((p) => p.id == productId);
            if (index != -1) {
              _products[index] = updatedProduct;
            }
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Product approved successfully'),
              backgroundColor: AppDesignSystem.success,
            ),
          );
          await ref.read(productProvider.notifier).fetchProducts(useCache: false);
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
            backgroundColor: AppDesignSystem.error,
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: AppDesignSystem.surface,
        title: Row(
          children: [
            Icon(Icons.error, color: AppDesignSystem.error),
            const SizedBox(width: 12),
            Text('Reject Product', style: AppDesignSystem.titleLarge),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Please provide a reason for rejection:', style: AppDesignSystem.bodyMedium),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              decoration: InputDecoration(
                labelText: 'Reason',
                hintText: 'Enter rejection reason',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: AppDesignSystem.outline),
                ),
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
          FilledButton(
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
            style: FilledButton.styleFrom(
              backgroundColor: AppDesignSystem.error,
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

      final notifier = ref.read(productManagementProvider.notifier);
      final updatedProduct = await notifier.updateProductStatus(
        productId,
        'rejected',
        reason,
      );

      if (updatedProduct != null) {
        logger.i('Product rejected successfully: ${updatedProduct.id}');
        await ProductNotificationHelper.showProductRejectedNotification(
          updatedProduct,
        );

        if (mounted) {
          setState(() {
            final index = _products.indexWhere((p) => p.id == productId);
            if (index != -1) {
              _products[index] = updatedProduct;
            }
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Product rejected'),
              backgroundColor: AppDesignSystem.warning,
            ),
          );

          await ref.read(productProvider.notifier).fetchProducts(useCache: false);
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
            backgroundColor: AppDesignSystem.error,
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
    List<Product> filtered = List<Product>.from(_allProducts);
    if (_selectedStatus != 'all') {
      filtered = filtered.where((product) {
        return _mapServerStatus(product.status) == _selectedStatus;
      }).toList();
    }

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

    if (user == null || !(user.isAdmin || user.isSeller)) {
      return Scaffold(
        body: Center(
          child: Text('You do not have permission to access this page'),
        ),
      );
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/ethiopian_pattern_bg.jpg',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppDesignSystem.warmCream.withValues(alpha: 0.85),
                    AppDesignSystem.warmCream.withValues(alpha: 0.95),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: WebLayout.isDesktopWeb(context)
                ? WebLayout.constrain(
                    Column(
                      children: [
                        _buildAppBar(),
                        _buildAnalyticsSummary(),
                        _buildSearchBar(),
                        Expanded(child: _buildBody()),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      _buildAppBar(),
                      _buildAnalyticsSummary(),
                      _buildSearchBar(),
                      Expanded(child: _buildBody()),
                    ],
                  ),
          ),
          if (_isLoading && _products.isNotEmpty)
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
              child: Container(
                color: Colors.black.withValues(alpha: 0.3),
                child: const Center(
                  child: Card(
                    elevation: 4,
                    child: Padding(
                      padding: EdgeInsets.all(AppDesignSystem.spaceXL),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(color: AppDesignSystem.warmGold),
                          SizedBox(height: 16),
                          Text('Processing...'),
                        ],
                      ),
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

  Widget _buildAppBar() {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: EdgeInsets.symmetric(
            vertical: AppDesignSystem.spaceMD,
            horizontal: AppDesignSystem.spaceLG,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.4),
            border: Border(
              bottom: BorderSide(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
          ),
          child: Row(
            children: [
              IconButton(
                icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppDesignSystem.warmBrown, size: 20),
                onPressed: () => Navigator.of(context).pop(),
              ),
              Expanded(
                child: Text(
                  'Manage Products',
                  style: AppDesignSystem.titleLarge.copyWith(color: AppDesignSystem.warmBrown),
                ),
              ),
              IconButton(
                icon: Icon(Icons.refresh, color: AppDesignSystem.warmBrown),
                onPressed: _loadProducts,
                tooltip: 'Refresh',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        decoration: BoxDecoration(
          color: AppDesignSystem.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppDesignSystem.shadow.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Search products...',
            hintStyle: TextStyle(color: AppDesignSystem.onSurfaceVariant),
            prefixIcon: Icon(Icons.search, color: AppDesignSystem.warmBrown),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(20),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          ),
          onChanged: (value) {
            setState(() {
              _searchQuery = value.trim();
              _products = _applyFilters();
            });
          },
        ),
      ),
    );
  }

  Widget _buildAnalyticsSummary() {
    final allCount = _products.length;
    final pendingCount = _products.where((p) => _mapServerStatus(p.status) == 'pending').length;
    final approvedCount = _products.where((p) => _mapServerStatus(p.status) == 'approved').length;
    final rejectedCount = _products.where((p) => _mapServerStatus(p.status) == 'rejected').length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
            decoration: BoxDecoration(
              color: AppDesignSystem.surface.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildSummaryItemClickable('All', 'all', allCount, AppDesignSystem.warmBrown),
                _buildSummaryItemClickable('Pending', 'pending', pendingCount, AppDesignSystem.warning),
                _buildSummaryItemClickable('Approved', 'approved', approvedCount, AppDesignSystem.success),
                _buildSummaryItemClickable('Rejected', 'rejected', rejectedCount, AppDesignSystem.error),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryItemClickable(String label, String status, int count, Color color) {
    final isSelected = _selectedStatus == status;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedStatus = status;
        });
        _loadProducts();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: isSelected ? Border.all(color: color, width: 2) : null,
        ),
        child: Column(
          children: [
            Text(
              count.toString(),
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _products.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: AppDesignSystem.warmGold));
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: AppDesignSystem.error),
            const SizedBox(height: 16),
            Text('Error: $_error', style: const TextStyle(color: AppDesignSystem.error, fontSize: 16)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _loadProducts,
              style: FilledButton.styleFrom(
                backgroundColor: AppDesignSystem.warmBrown,
                foregroundColor: Colors.white,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }
    if (_products.isEmpty) {
      final isFiltered = _selectedStatus != 'all';
      return RefreshIndicator(
        onRefresh: _loadProducts,
        color: AppDesignSystem.warmGold,
        child: ListView(
          padding: const EdgeInsets.all(40),
          children: [
            SizedBox(height: 60),
            Icon(Icons.inventory_2_outlined, size: 120, color: AppDesignSystem.warmBrown.withValues(alpha: 0.4)),
            const SizedBox(height: 24),
            Center(
              child: Text(
                isFiltered ? 'No $_selectedStatus products found' : 'No products found',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppDesignSystem.onSurface,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 24),
            if (!isFiltered)
              FilledButton.icon(
                onPressed: () {
                  context.pushNamed('addProduct');
                },
                icon: const Icon(Icons.add),
                label: const Text('Add Your First Product'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppDesignSystem.warmBrown,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                ),
              )
            else
              OutlinedButton(
                onPressed: () {
                  setState(() {
                    _selectedStatus = 'all';
                  });
                  _loadProducts();
                },
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: AppDesignSystem.warmBrown),
                  foregroundColor: AppDesignSystem.warmBrown,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                ),
                child: const Text('Show All Products'),
              ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadProducts,
      color: AppDesignSystem.warmGold,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _products.length,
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
    final canEdit = isAdmin || isProductOwner;
    final mappedStatus = _mapServerStatus(product.status);
    Color statusColor;
    IconData statusIcon;
    switch (mappedStatus) {
      case 'approved':
        statusColor = AppDesignSystem.success;
        statusIcon = Icons.check_circle;
        break;
      case 'rejected':
        statusColor = AppDesignSystem.error;
        statusIcon = Icons.cancel;
        break;
      case 'pending':
      default:
        statusColor = AppDesignSystem.warning;
        statusIcon = Icons.hourglass_top;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              color: AppDesignSystem.surface.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: statusColor.withValues(alpha: 0.2), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: AppDesignSystem.shadow.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: canEdit ? () {
                  context.pushNamed('editProduct', pathParameters: {'id': product.id});
                } : null,
                child: Padding(
                  padding: const EdgeInsets.all(AppDesignSystem.spaceMD),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: SizedBox(
                          width: 100,
                          height: 100,
                          child: product.images.isNotEmpty
                              ? Image.network(
                                  product.images.first,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => Container(
                                    color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                                    child: Center(child: Icon(Icons.broken_image, color: AppDesignSystem.warmBrown, size: 40)),
                                  ),
                                )
                              : Container(
                                  color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                                  child: Center(child: Icon(Icons.image, color: AppDesignSystem.warmBrown, size: 40)),
                                ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    product.name,
                                    style: AppDesignSystem.titleMedium.copyWith(
                                      color: AppDesignSystem.warmBrown,
                                      fontWeight: FontWeight.w800,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: statusColor.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(statusIcon, color: statusColor, size: 16),
                                      const SizedBox(width: 6),
                                      Text(
                                        mappedStatus.toUpperCase(),
                                        style: TextStyle(
                                          color: statusColor,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              product.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppDesignSystem.bodyMedium.copyWith(
                                color: AppDesignSystem.warmBrown.withValues(alpha: 0.8),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                PriceDisplay(
                                  product.price,
                                  sourceCurrency: product.currency,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 18,
                                    color: AppDesignSystem.warmGold,
                                  ),
                                ),
                                if (canEdit) _buildProductActions(product),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProductActions(Product product) {
    final mappedStatus = _mapServerStatus(product.status);
    final authState = ref.read(authServiceProvider);
    final isAdmin = authState.user?.isAdmin == true;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.edit, color: AppDesignSystem.warmBrown, size: 24),
          tooltip: 'Edit',
          onPressed: () {
            context.pushNamed('editProduct', pathParameters: {'id': product.id});
          },
        ),
        IconButton(
          icon: const Icon(Icons.delete, color: AppDesignSystem.error, size: 24),
          tooltip: 'Delete',
          onPressed: () => _showDeleteConfirmation(product),
        ),
        if (isAdmin && mappedStatus == 'pending')
          IconButton(
            icon: const Icon(Icons.check_circle, color: AppDesignSystem.success, size: 24),
            tooltip: 'Approve',
            onPressed: () => _approveProduct(product.id),
          ),
        if (isAdmin && mappedStatus == 'pending')
          IconButton(
            icon: const Icon(Icons.cancel, color: AppDesignSystem.error, size: 24),
            tooltip: 'Reject',
            onPressed: () => _showRejectDialog(product.id),
          ),
      ],
    );
  }

  void _showDeleteConfirmation(Product product) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          backgroundColor: AppDesignSystem.surface,
          title: Row(
            children: [
              Icon(Icons.warning, color: AppDesignSystem.error),
              const SizedBox(width: 12),
              Text('Confirm Deletion', style: AppDesignSystem.titleLarge),
            ],
          ),
          content: Text('Are you sure you want to delete "${product.name}"?', style: AppDesignSystem.bodyMedium),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('CANCEL'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(context).pop();
                _deleteProduct(product.id);
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppDesignSystem.error,
                foregroundColor: Colors.white,
              ),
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
    if (user?.isSeller == true || user?.isAdmin == true) {
      return FloatingActionButton.extended(
        onPressed: () {
          context.pushNamed('addProduct');
        },
        backgroundColor: AppDesignSystem.warmBrown,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Product', style: TextStyle(fontWeight: FontWeight.w700)),
      );
    }
    return const SizedBox.shrink();
  }
}
