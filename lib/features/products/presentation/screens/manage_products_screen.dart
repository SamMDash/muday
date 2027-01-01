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
import 'package:zemen/core/design/muday_glass_surface.dart';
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

      const pageSize = 1000;
      final firstPage = await _productService.fetchProducts(
        filter: filter,
        page: 1,
        limit: pageSize,
        useCache: false,
      );
      final totalPages = int.tryParse(firstPage['pages']?.toString() ?? '') ?? 1;
      final fetchedProducts = <Product>[];

      for (var page = 1; page <= totalPages; page++) {
        final result = page == 1
            ? firstPage
            : await _productService.fetchProducts(
                filter: filter,
                page: page,
                limit: pageSize,
                useCache: false,
              );
        final returnedPage = int.tryParse(result['page']?.toString() ?? '') ?? 0;
        if (returnedPage != page) {
          throw StateError('The complete product catalogue could not be loaded. Refresh and try again.');
        }
        final rows = result['products'] as List<dynamic>? ?? const [];
        fetchedProducts.addAll(rows.map((item) {
          if (item is Product) return item;
          return Product.fromJson(Map<String, dynamic>.from(item as Map));
        }));
        if (rows.isEmpty) break;
      }

      final sellerProducts = user != null && user.isSeller && !user.isAdmin
          ? fetchedProducts.where((product) => product.sellerId == user.id).toList()
          : fetchedProducts;

      logger.i('Loaded ${sellerProducts.length} products across ${totalPages} page(s).');

      if (mounted) {
        setState(() {
          _allProducts = sellerProducts;
          _products = _applyFilters();
          logger.i('Applied filters; displaying ${_products.length} products');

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

  Future<void> _toggleListingVisibility(Product product) async {
    final nextState = product.listingState == 'paused' ? 'active' : 'paused';
    final notifier = ref.read(productManagementProvider.notifier);
    final updated = await notifier.setListingState(product.id, nextState);
    if (!mounted) return;
    if (updated == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ref.read(productManagementProvider).errorMessage ?? 'Could not update listing visibility.'),
          backgroundColor: AppDesignSystem.error,
        ),
      );
      return;
    }
    setState(() {
      final index = _allProducts.indexWhere((item) => item.id == product.id);
      if (index != -1) _allProducts[index] = updated;
      _products = _applyFilters();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(nextState == 'paused' ? 'Listing paused and hidden from buyers.' : 'Listing reactivated.')),
    );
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
          _allProducts.removeWhere((product) => product.id == productId);
          _products = _applyFilters();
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
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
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
            ColoredBox(
              color: Colors.black.withValues(alpha: 0.28),
              child: Center(
                child: Card(
                  color: AppDesignSystem.surface,
                  child: Padding(
                    padding: EdgeInsets.all(AppDesignSystem.spaceXL),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: AppDesignSystem.primary),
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

  Widget _buildAppBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 16, 12),
      decoration: BoxDecoration(
        color: Colors.transparent,
        border: Border(
          bottom: BorderSide(color: AppDesignSystem.outlineVariant.withValues(alpha: 0.28)),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: AppDesignSystem.onSurface),
            onPressed: () => Navigator.of(context).pop(),
            tooltip: 'Back',
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Product catalogue',
                  style: AppDesignSystem.titleLarge.copyWith(
                    color: AppDesignSystem.onSurface,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'Review, update and manage your listings',
                  style: AppDesignSystem.bodySmall.copyWith(
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton.filledTonal(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadProducts,
            tooltip: 'Refresh products',
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search by product name or description',
          hintStyle: TextStyle(color: AppDesignSystem.onSurfaceVariant),
          prefixIcon: Icon(Icons.search_rounded, color: AppDesignSystem.onSurfaceVariant),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  tooltip: 'Clear search',
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _searchQuery = '';
                      _products = _applyFilters();
                    });
                  },
                  icon: const Icon(Icons.close_rounded),
                )
              : null,
          filled: true,
          fillColor: AppDesignSystem.surface,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: AppDesignSystem.outlineVariant),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: AppDesignSystem.outlineVariant),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: AppDesignSystem.primary, width: 1.4),
          ),
        ),
        onChanged: (value) {
          setState(() {
            _searchQuery = value.trim();
            _products = _applyFilters();
          });
        },
      ),
    );
  }

  Widget _buildAnalyticsSummary() {
    final allCount = _allProducts.length;
    final pendingCount = _allProducts.where((p) => _mapServerStatus(p.status) == 'pending').length;
    final approvedCount = _allProducts.where((p) => _mapServerStatus(p.status) == 'approved').length;
    final rejectedCount = _allProducts.where((p) => _mapServerStatus(p.status) == 'rejected').length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _buildSummaryItemClickable('All', 'all', allCount, AppDesignSystem.onSurface),
          _buildSummaryItemClickable('Pending', 'pending', pendingCount, AppDesignSystem.warning),
          _buildSummaryItemClickable('Approved', 'approved', approvedCount, AppDesignSystem.success),
          _buildSummaryItemClickable('Rejected', 'rejected', rejectedCount, AppDesignSystem.error),
        ],
      ),
    );
  }

  Widget _buildSummaryItemClickable(String label, String status, int count, Color color) {
    final isSelected = _selectedStatus == status;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          setState(() {
            _selectedStatus = status;
            _products = _applyFilters();
          });
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 76),
          child: MudayGlassSurface(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            borderRadius: 14,
            blur: 10,
            tintOpacity: isSelected ? 0.82 : 0.58,
            borderOpacity: isSelected ? 0.72 : 0.38,
            shadow: false,
            child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? color : AppDesignSystem.onSurfaceVariant,
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                count.toString(),
                style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w800),
              ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _products.isEmpty) {
      return Center(child: CircularProgressIndicator(color: AppDesignSystem.warmGold));
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: AppDesignSystem.error),
            const SizedBox(height: 16),
            Text('Error: $_error', style: TextStyle(color: AppDesignSystem.error, fontSize: 16)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _loadProducts,
              style: FilledButton.styleFrom(
                backgroundColor: AppDesignSystem.heading,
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
            Icon(Icons.inventory_2_outlined, size: 120, color: AppDesignSystem.heading.withValues(alpha: 0.4)),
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
                  backgroundColor: AppDesignSystem.heading,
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
                  side: BorderSide(color: AppDesignSystem.heading),
                  foregroundColor: AppDesignSystem.heading,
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
    final user = ref.read(authServiceProvider).user;
    final isAdmin = user?.isAdmin == true;
    final isSeller = user?.isSeller == true;
    final isProductOwner = isSeller && user?.id == product.sellerId;
    final canEdit = isAdmin || isProductOwner;
    final mappedStatus = _mapServerStatus(product.status);
    final Color statusColor;
    final IconData statusIcon;
    switch (mappedStatus) {
      case 'approved':
        statusColor = AppDesignSystem.success;
        statusIcon = Icons.check_circle_rounded;
        break;
      case 'rejected':
        statusColor = AppDesignSystem.error;
        statusIcon = Icons.cancel_rounded;
        break;
      case 'inactive':
        statusColor = AppDesignSystem.onSurfaceVariant;
        statusIcon = Icons.pause_circle_outline_rounded;
        break;
      case 'pending':
      default:
        statusColor = AppDesignSystem.warning;
        statusIcon = Icons.schedule_rounded;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: canEdit
              ? () => context.pushNamed('editProduct', pathParameters: {'id': product.id})
              : null,
          child: MudayGlassSurface(
            padding: const EdgeInsets.all(13),
            borderRadius: 18,
            blur: 14,
            tintOpacity: 0.70,
            borderOpacity: 0.48,
            shadow: false,
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(13),
                      child: SizedBox(
                        width: 88,
                        height: 96,
                        child: product.images.isNotEmpty
                            ? Image.network(
                                product.images.first,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => _buildProductImagePlaceholder(),
                              )
                            : _buildProductImagePlaceholder(),
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  product.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppDesignSystem.titleMedium.copyWith(
                                    color: AppDesignSystem.onSurface,
                                    fontWeight: FontWeight.w700,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                                decoration: BoxDecoration(
                                  color: statusColor.withValues(alpha: 0.11),
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(statusIcon, color: statusColor, size: 13),
                                    const SizedBox(width: 4),
                                    Text(
                                      product.listingState == 'paused' && mappedStatus == 'approved'
                                          ? 'APPROVED · PAUSED'
                                          : mappedStatus.toUpperCase(),
                                      style: TextStyle(color: statusColor, fontSize: 9, fontWeight: FontWeight.w800),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          Text(
                            product.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppDesignSystem.bodySmall.copyWith(
                              color: AppDesignSystem.onSurfaceVariant,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 8),
                          PriceDisplay(
                            product.price,
                            sourceCurrency: product.currency,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              color: AppDesignSystem.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (canEdit) ...[
                  const SizedBox(height: 10),
                  Divider(height: 1, color: AppDesignSystem.outlineVariant),
                  Align(
                    alignment: Alignment.centerRight,
                    child: _buildProductActions(product),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProductImagePlaceholder() {
    return ColoredBox(
      color: AppDesignSystem.surfaceContainer,
      child: Center(
        child: Icon(Icons.image_outlined, color: AppDesignSystem.onSurfaceVariant, size: 30),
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
          icon: Icon(Icons.edit, color: AppDesignSystem.heading, size: 24),
          tooltip: 'Edit',
          onPressed: () {
            context.pushNamed('editProduct', pathParameters: {'id': product.id});
          },
        ),
        if (!isAdmin && mappedStatus == 'approved')
          IconButton(
            icon: Icon(
              product.listingState == 'paused' ? Icons.play_circle_outline_rounded : Icons.pause_circle_outline_rounded,
              color: AppDesignSystem.primary,
              size: 24,
            ),
            tooltip: product.listingState == 'paused' ? 'Reactivate listing' : 'Pause listing',
            onPressed: () => _toggleListingVisibility(product),
          ),
        IconButton(
          icon: Icon(Icons.delete, color: AppDesignSystem.error, size: 24),
          tooltip: 'Delete',
          onPressed: () => _showDeleteConfirmation(product),
        ),
        if (isAdmin && mappedStatus == 'pending')
          IconButton(
            icon: Icon(Icons.check_circle, color: AppDesignSystem.success, size: 24),
            tooltip: 'Approve',
            onPressed: () => _approveProduct(product.id),
          ),
        if (isAdmin && mappedStatus == 'pending')
          IconButton(
            icon: Icon(Icons.cancel, color: AppDesignSystem.error, size: 24),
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
    final sellerProfile = user?.sellerProfile;
    final sellerApproved = sellerProfile?['approvalStatus'] == 'approved' ||
        sellerProfile?['approval_status'] == 'approved' ||
        sellerProfile?['isVerified'] == true ||
        sellerProfile?['isVerified'] == 'true';
    if (user?.isAdmin == true || (user?.isSeller == true && sellerApproved)) {
      return FloatingActionButton.extended(
        onPressed: () {
          context.pushNamed('addProduct');
        },
        backgroundColor: AppDesignSystem.heading,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Product', style: TextStyle(fontWeight: FontWeight.w700)),
      );
    }
    return const SizedBox.shrink();
  }
}
