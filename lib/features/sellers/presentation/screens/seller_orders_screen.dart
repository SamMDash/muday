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

  Future<void> _confirmDirectSettlement(OrderFulfillmentModel fulfillment) async {
    String method = 'cash';
    final referenceController = TextEditingController();
    final notesController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Confirm payment received'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Record the direct payment for package #${fulfillment.shortOrderId}. This does not mark a platform payment as paid.'),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: method,
                decoration: const InputDecoration(labelText: 'Payment method'),
                items: const [
                  DropdownMenuItem(value: 'cash', child: Text('Cash')),
                  DropdownMenuItem(value: 'bank_transfer', child: Text('Bank transfer')),
                  DropdownMenuItem(value: 'telebirr', child: Text('Telebirr')),
                  DropdownMenuItem(value: 'mobile_money', child: Text('Other mobile money')),
                  DropdownMenuItem(value: 'other', child: Text('Other')),
                ],
                onChanged: (value) => setDialogState(() => method = value ?? 'cash'),
              ),
              const SizedBox(height: 10),
              TextField(controller: referenceController, maxLength: 200, decoration: const InputDecoration(labelText: 'Reference (optional)')),
              TextField(controller: notesController, maxLength: 1000, decoration: const InputDecoration(labelText: 'Note (optional)')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Confirm received')),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) {
      referenceController.dispose();
      notesController.dispose();
      return;
    }
    try {
      await ref.read(sellerFulfillmentServiceProvider).confirmDirectSettlement(
        fulfillmentId: fulfillment.id,
        method: method,
        reference: referenceController.text,
        notes: notesController.text,
      );
      if (!mounted) return;
      ref.invalidate(sellerFulfillmentsProvider);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Direct payment receipt recorded.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: AppDesignSystem.error));
    } finally {
      referenceController.dispose();
      notesController.dispose();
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
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 16, 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(bottom: BorderSide(color: theme.colorScheme.outlineVariant)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            onPressed: () => Navigator.pop(context),
            icon: Icon(Icons.arrow_back_rounded, color: theme.colorScheme.onSurface),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Orders & fulfillment', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.35)),
                Text('Track, pack and dispatch customer orders', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
          IconButton.filledTonal(
            tooltip: 'Refresh orders',
            onPressed: () {
              ref.invalidate(sellerFulfillmentsProvider);
              ref.invalidate(sellerFulfillmentSummaryProvider);
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips(String activeFilter, Map<String, dynamic>? summary) {
    return SizedBox(
      height: 54,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 9, 16, 8),
        itemCount: _filterTabs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = _filterTabs[index];
          final selected = activeFilter == filter;
          final theme = Theme.of(context);
          return ChoiceChip(
            label: Text(_filterLabel(filter, summary), style: TextStyle(fontSize: 11, fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
            selected: selected,
            showCheckmark: false,
            selectedColor: theme.colorScheme.primaryContainer,
            backgroundColor: theme.colorScheme.surface,
            labelStyle: TextStyle(color: selected ? theme.colorScheme.onPrimaryContainer : theme.colorScheme.onSurfaceVariant),
            side: BorderSide(color: selected ? theme.colorScheme.primary.withValues(alpha: 0.55) : theme.colorScheme.outlineVariant),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
            visualDensity: VisualDensity.compact,
            onSelected: (_) => ref.read(sellerFulfillmentFilterProvider.notifier).state = filter,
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
    final theme = Theme.of(context);
    final statusColor = _statusColor(f.status);
    final shippingAddress = f.shippingAddress ?? const <String, dynamic>{};
    final customerName = shippingAddress['full_name']?.toString() ?? f.buyerDisplayName ?? f.buyerName ?? 'Verified Customer';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Order #${f.shortOrderId}', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.2)),
                        const SizedBox(height: 3),
                        Text(f.formattedCreatedAt, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                    decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.11), borderRadius: BorderRadius.circular(9)),
                    child: Text(f.statusDisplay, style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.person_outline_rounded, size: 16, color: theme.colorScheme.onSurfaceVariant),
                  const SizedBox(width: 7),
                  Expanded(child: Text(customerName, style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600))),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('DELIVERY ADDRESS', style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: 0.7, color: theme.colorScheme.onSurfaceVariant)),
                    const SizedBox(height: 5),
                    if (shippingAddress.isEmpty)
                      Text('Delivery address unavailable. Contact the buyer before dispatch.', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error))
                    else
                      Text(
                        [
                          shippingAddress['address_line1'],
                          shippingAddress['address_line2'],
                          [shippingAddress['city'], shippingAddress['state'], shippingAddress['postal_code']].where((v) => v != null && v.toString().isNotEmpty).join(', '),
                          shippingAddress['country'],
                        ].where((v) => v != null && v.toString().isNotEmpty).join('\n'),
                        style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
                      ),
                    if ((shippingAddress['phone_number'] ?? '').toString().isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text('Phone: ${shippingAddress['phone_number']}', style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700, color: theme.colorScheme.primary)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ...f.items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(9),
                      child: item.image.isNotEmpty
                          ? Image.network(
                              normalizeImageUrlForDisplay(item.image),
                              width: 46,
                              height: 46,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _buildItemPlaceholder(),
                            )
                          : _buildItemPlaceholder(),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 3),
                          Text('${item.qty} × ${f.currency} ${item.price.toStringAsFixed(2)}', style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('${f.currency} ${(item.price * item.qty).toStringAsFixed(2)}', style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700)),
                  ],
                ),
              )),
              Divider(height: 18, color: theme.colorScheme.outlineVariant),
              Row(
                children: [
                  Expanded(
                    child: f.trackingNumber != null && f.trackingNumber!.isNotEmpty
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(f.shippingCarrier ?? 'Courier', style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                              Text(f.trackingNumber!, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w700)),
                            ],
                          )
                        : Text('Order total', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  ),
                  PriceDisplay(
                    f.subtotal,
                    sourceCurrency: f.currency,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: theme.colorScheme.primary),
                  ),
                ],
              ),
              if (f.paymentMethod == 'direct') ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                  child: f.directSettlementConfirmedAt != null
                      ? Text(
                          'Payment received · ${f.directSettlementMethod ?? 'Direct'} · ${f.currency} ${(f.directSettlementAmount ?? f.subtotal).toStringAsFixed(2)}',
                          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w700),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Direct payment has not been confirmed as received.', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                            const SizedBox(height: 7),
                            OutlinedButton.icon(
                              onPressed: () => _confirmDirectSettlement(f),
                              icon: const Icon(Icons.receipt_long_outlined, size: 17),
                              label: const Text('Confirm payment received'),
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 12),
              ],
              if (f.canProcess || f.canShip || f.canDeliver)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _openFulfillmentDialog(f),
                    icon: Icon(f.canProcess ? Icons.play_arrow_rounded : f.canShip ? Icons.local_shipping_outlined : Icons.check_circle_outline_rounded, size: 17),
                    label: Text(f.canProcess ? 'Accept & start processing' : f.canShip ? 'Prepare shipment' : 'Mark as delivered'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(11)),
                  child: Text(
                    f.status == 'pending'
                        ? (f.paymentMethod == 'direct' ? 'Direct settlement · confirm arrangements, then accept to start processing' : f.isPaid ? 'Payment recorded · awaiting processing' : 'Waiting for payment confirmation')
                        : f.status == 'delivered'
                            ? 'Delivered · ${f.formattedDeliveredAt}'
                            : 'Package cancelled',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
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
    _selectedStatus = widget.fulfillment.canProcess ? 'processing' : widget.fulfillment.canShip ? 'shipped' : 'delivered';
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
                if (widget.fulfillment.canProcess) ...[
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Start Processing')),
                      selected: _selectedStatus == 'processing',
                      selectedColor: AppDesignSystem.warmGold,
                      onSelected: (_) => setState(() => _selectedStatus = 'processing'),
                    ),
                  ),
                ] else if (widget.fulfillment.canShip) ...[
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
