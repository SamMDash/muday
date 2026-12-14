import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/orders/data/models/order_fulfillment_model.dart';
import 'package:zemen/features/sellers/presentation/providers/seller_fulfillment_provider.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import 'package:zemen/shared/widgets/price_display.dart';

class SellerOrdersScreen extends ConsumerStatefulWidget {
  const SellerOrdersScreen({super.key});

  @override
  ConsumerState<SellerOrdersScreen> createState() => _SellerOrdersScreenState();
}

class _SellerOrdersScreenState extends ConsumerState<SellerOrdersScreen> {
  final List<String> _filterTabs = ['all', 'pending', 'processing', 'shipped', 'delivered', 'cancelled'];

  String _filterLabel(String filter, Map<String, dynamic>? summary) {
    switch (filter) {
      case 'all':
        final count = summary?['total_orders'];
        return count != null ? 'All ($count)' : 'All';
      case 'pending':
        return 'Awaiting payment';
      case 'processing':
        final count = summary?['processing'];
        return count != null ? 'Processing ($count)' : 'Processing';
      case 'shipped':
        final count = summary?['shipped'];
        return count != null ? 'Shipped ($count)' : 'Shipped';
      case 'delivered':
        final count = summary?['delivered'];
        return count != null ? 'Delivered ($count)' : 'Delivered';
      case 'cancelled':
        final count = summary?['cancelled'];
        return count != null ? 'Cancelled ($count)' : 'Cancelled';
      default:
        return filter;
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'delivered':
        return AppDesignSystem.success;
      case 'shipped':
        return AppDesignSystem.info;
      case 'processing':
        return AppDesignSystem.warning;
      case 'cancelled':
        return AppDesignSystem.error;
      default:
        return AppDesignSystem.onSurfaceVariant;
    }
  }

  void _openFulfillmentDialog(OrderFulfillmentModel fulfillment) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _FulfillmentUpdateSheet(
        fulfillment: fulfillment,
        onSuccess: () {
          ref.invalidate(sellerFulfillmentsProvider);
          ref.invalidate(sellerFulfillmentSummaryProvider);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeFilter = ref.watch(sellerFulfillmentFilterProvider);
    final fulfillmentsAsync = ref.watch(sellerFulfillmentsProvider);
    final summaryAsync = ref.watch(sellerFulfillmentSummaryProvider);
    final summary = summaryAsync.asData?.value;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
            child: Column(
              children: [
                _buildAppBar(context),
                _buildFilterChips(activeFilter, summary),
                Expanded(
                  child: RefreshIndicator(
                    color: AppDesignSystem.warmGold,
                    onRefresh: () async {
                      ref.invalidate(sellerFulfillmentsProvider);
                      ref.invalidate(sellerFulfillmentSummaryProvider);
                    },
                    child: fulfillmentsAsync.when(
                      data: (fulfillments) {
                        if (fulfillments.isEmpty) {
                          return _buildEmptyState(activeFilter);
                        }
                        return _buildFulfillmentList(fulfillments);
                      },
                      loading: () => Center(
                        child: CircularProgressIndicator(color: AppDesignSystem.warmGold),
                      ),
                      error: (err, _) => _buildErrorState(err.toString()),
                    ),
                  ),
                ),
              ],
            ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.88),
            border: Border(
              bottom: BorderSide(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
              ),
            ),
          ),
          child: Row(
            children: [
              IconButton(
                icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppDesignSystem.heading, size: 20),
                onPressed: () => Navigator.pop(context),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Order Fulfillment Portal',
                  style: AppDesignSystem.titleMedium.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppDesignSystem.heading,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.refresh_rounded, color: AppDesignSystem.heading),
                tooltip: 'Refresh Orders',
                onPressed: () {
                  ref.invalidate(sellerFulfillmentsProvider);
                  ref.invalidate(sellerFulfillmentSummaryProvider);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChips(String activeFilter, Map<String, dynamic>? summary) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _filterTabs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = _filterTabs[index];
          final isSelected = activeFilter == filter;
          return ChoiceChip(
            label: Text(
              _filterLabel(filter, summary),
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected
                    ? Theme.of(context).colorScheme.onPrimary
                    : Theme.of(context).colorScheme.onSurface,
              ),
            ),
            selected: isSelected,
            selectedColor: Theme.of(context).colorScheme.primary,
            backgroundColor: Theme.of(context).colorScheme.surfaceVariant,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: isSelected ? AppDesignSystem.warmGold : AppDesignSystem.warmGold.withValues(alpha: 0.2),
              ),
            ),
            onSelected: (_) {
              ref.read(sellerFulfillmentFilterProvider.notifier).state = filter;
            },
          );
        },
      ),
    );
  }

  Widget _buildFulfillmentList(List<OrderFulfillmentModel> fulfillments) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: fulfillments.length + (WebLayout.isDesktopWeb(context) ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == fulfillments.length) {
          return const WebFooter();
        }
        final fulfillment = fulfillments[index];
        return _buildFulfillmentCard(fulfillment);
      },
    );
  }

  Widget _buildFulfillmentCard(OrderFulfillmentModel f) {
    final statusColor = _statusColor(f.status);
    final customerName = f.buyerDisplayName ?? f.buyerName ?? 'Verified Customer';

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppDesignSystem.warmGold.withValues(alpha: 0.25)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Order ID, Date, Status Chip
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Order #${f.shortOrderId}',
                      style: AppDesignSystem.titleMedium.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppDesignSystem.heading,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      f.formattedCreatedAt,
                      style: AppDesignSystem.labelSmall.copyWith(
                        color: AppDesignSystem.heading.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    f.statusDisplay.toUpperCase(),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 20, thickness: 0.5),

            // Customer info
            Row(
              children: [
                Icon(Icons.person_outline_rounded, size: 16, color: AppDesignSystem.warmGold),
                const SizedBox(width: 6),
                Text(
                  'Customer: $customerName',
                  style: AppDesignSystem.bodySmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppDesignSystem.heading,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Items list
            ...f.items.map((item) => Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: item.image.isNotEmpty
                        ? Image.network(
                            normalizeImageUrlForDisplay(item.image),
                            width: 44,
                            height: 44,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _buildItemPlaceholder(),
                          )
                        : _buildItemPlaceholder(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: AppDesignSystem.bodyMedium.copyWith(fontWeight: FontWeight.w700),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'Qty: ${item.qty} × ${f.currency} ${item.price.toStringAsFixed(2)}',
                          style: AppDesignSystem.labelSmall.copyWith(
                            color: AppDesignSystem.heading.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${f.currency} ${(item.price * item.qty).toStringAsFixed(2)}',
                    style: AppDesignSystem.labelMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppDesignSystem.heading,
                    ),
                  ),
                ],
              ),
            )),

            const Divider(height: 16, thickness: 0.5),

            // Subtotal & Tracking summary
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (f.trackingNumber != null && f.trackingNumber!.isNotEmpty)
                  Expanded(
                    child: Text(
                      '${f.shippingCarrier ?? 'Courier'}: ${f.trackingNumber}',
                      style: AppDesignSystem.labelSmall.copyWith(
                        color: AppDesignSystem.info,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  )
                else
                  const Text(''),
                Row(
                  children: [
                    Text('Package Subtotal: ', style: TextStyle(fontSize: 12, color: AppDesignSystem.onSurfaceSecondary)),
                    PriceDisplay(
                      f.subtotal,
                      sourceCurrency: f.currency,
                      style: AppDesignSystem.titleSmall.copyWith(
                        fontWeight: FontWeight.w900,
                        color: AppDesignSystem.warmGold,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Action Button
            if (f.canShip || f.canDeliver)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _openFulfillmentDialog(f),
                  icon: Icon(
                    f.canShip ? Icons.local_shipping_outlined : Icons.check_circle_outline,
                    size: 18,
                  ),
                  label: Text(
                    f.canShip ? 'Ship Package & Add Tracking' : 'Mark as Delivered',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppDesignSystem.warmGold,
                    foregroundColor: AppDesignSystem.heading,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    f.status == 'pending'
                        ? (f.isPaid
                            ? 'Payment recorded · awaiting processing'
                            : 'Waiting for payment confirmation')
                        : f.status == 'delivered'
                            ? 'Package Delivered (${f.formattedDeliveredAt})'
                            : 'Package Cancelled',
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemPlaceholder() {
    return Container(
      width: 44,
      height: 44,
      color: AppDesignSystem.surfaceVariant,
      child: const Icon(Icons.image, size: 20, color: Colors.grey),
    );
  }

  Widget _buildEmptyState(String filter) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined, size: 64, color: AppDesignSystem.warmGold),
            const SizedBox(height: 16),
            Text(
              'No ${filter != 'all' ? filter.toUpperCase() : ''} Orders Found',
              style: AppDesignSystem.titleMedium.copyWith(
                fontWeight: FontWeight.w800,
                color: AppDesignSystem.heading,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Customer orders for your products will appear here for fulfillment.',
              textAlign: TextAlign.center,
              style: AppDesignSystem.bodySmall.copyWith(
                color: AppDesignSystem.heading.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline_rounded, size: 60, color: AppDesignSystem.error),
            const SizedBox(height: 16),
            Text(
              'Failed to load orders: $error',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppDesignSystem.error),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => ref.invalidate(sellerFulfillmentsProvider),
              style: ElevatedButton.styleFrom(backgroundColor: AppDesignSystem.warmGold),
              child: Text('Retry', style: TextStyle(color: AppDesignSystem.heading)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Modal bottom sheet for updating shipment status and tracking details
class _FulfillmentUpdateSheet extends ConsumerStatefulWidget {
  final OrderFulfillmentModel fulfillment;
  final VoidCallback onSuccess;

  const _FulfillmentUpdateSheet({
    required this.fulfillment,
    required this.onSuccess,
  });

  @override
  ConsumerState<_FulfillmentUpdateSheet> createState() => _FulfillmentUpdateSheetState();
}

class _FulfillmentUpdateSheetState extends ConsumerState<_FulfillmentUpdateSheet> {
  late String _selectedStatus;
  late TextEditingController _carrierController;
  late TextEditingController _trackingController;
  late TextEditingController _notesController;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.fulfillment.canShip ? 'shipped' : 'delivered';
    _carrierController = TextEditingController(text: widget.fulfillment.shippingCarrier ?? 'Ethiopian Postal Service');
    _trackingController = TextEditingController(text: widget.fulfillment.trackingNumber ?? '');
    _notesController = TextEditingController(text: widget.fulfillment.fulfillmentNotes ?? '');
  }

  @override
  void dispose() {
    _carrierController.dispose();
    _trackingController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_selectedStatus == 'shipped') {
      if (_carrierController.text.trim().isEmpty ||
          _trackingController.text.trim().isEmpty) {
        setState(() {
          _errorMessage =
              'Enter the shipping carrier and tracking number before dispatch.';
        });
        return;
      }
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final service = ref.read(sellerFulfillmentServiceProvider);
      await service.updateFulfillmentStatus(
        fulfillmentId: widget.fulfillment.id,
        status: _selectedStatus,
        shippingCarrier: _carrierController.text,
        trackingNumber: _trackingController.text,
        notes: _notesController.text,
      );

      if (mounted) {
        Navigator.pop(context);
        widget.onSuccess();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Order #${widget.fulfillment.shortOrderId} marked as ${_selectedStatus.toUpperCase()}!'),
            backgroundColor: AppDesignSystem.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorMessage = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppDesignSystem.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Update Shipment Fulfillment',
              style: AppDesignSystem.titleMedium.copyWith(
                fontWeight: FontWeight.w800,
                color: AppDesignSystem.heading,
              ),
            ),
            Text(
              'Order #${widget.fulfillment.shortOrderId} • ${widget.fulfillment.items.length} items',
              style: AppDesignSystem.labelSmall.copyWith(color: AppDesignSystem.onSurfaceSecondary),
            ),
            const SizedBox(height: 20),

            if (_errorMessage != null)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppDesignSystem.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: AppDesignSystem.error, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(color: AppDesignSystem.error, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),

            // Status selection
            Text('Fulfillment Status', style: AppDesignSystem.labelLarge.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              children: [
                if (widget.fulfillment.canShip) ...[
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Mark as Shipped')),
                      selected: _selectedStatus == 'shipped',
                      selectedColor: AppDesignSystem.warmGold,
                      onSelected: (_) => setState(() => _selectedStatus = 'shipped'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Cancel Item')),
                      selected: _selectedStatus == 'cancelled',
                      selectedColor: AppDesignSystem.error.withValues(alpha: 0.3),
                      onSelected: (_) => setState(() => _selectedStatus = 'cancelled'),
                    ),
                  ),
                ] else if (widget.fulfillment.canDeliver) ...[
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Mark as Delivered')),
                      selected: _selectedStatus == 'delivered',
                      selectedColor: AppDesignSystem.success.withValues(alpha: 0.3),
                      onSelected: (_) => setState(() => _selectedStatus = 'delivered'),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),

            // Carrier input
            if (_selectedStatus == 'shipped') ...[
              Text('Shipping Carrier / Courier', style: AppDesignSystem.labelLarge.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _carrierController,
                decoration: InputDecoration(
                  hintText: 'e.g. Ethiopian Postal Service, DHL, Courier',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
              const SizedBox(height: 14),

              Text('Tracking Number', style: AppDesignSystem.labelLarge.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _trackingController,
                decoration: InputDecoration(
                  hintText: 'e.g. ETH-12345678',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
              const SizedBox(height: 14),
            ],

            Text('Fulfillment Notes (Optional)', style: AppDesignSystem.labelLarge.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            TextFormField(
              controller: _notesController,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'e.g. Dispatched package via local express delivery',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppDesignSystem.warmGold,
                  foregroundColor: AppDesignSystem.heading,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isSaving
                    ? SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppDesignSystem.heading),
                      )
                    : Text(
                        'Confirm Fulfillment (${_selectedStatus.toUpperCase()})',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
