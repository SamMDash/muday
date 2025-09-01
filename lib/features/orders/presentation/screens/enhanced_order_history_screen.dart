import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:zemen/features/orders/data/models/order_model.dart';
import 'package:zemen/features/orders/presentation/providers/order_provider.dart';
import 'package:zemen/features/orders/presentation/screens/order_details_screen.dart';
import 'package:zemen/shared/widgets/app_bar_widget.dart';
import 'package:zemen/features/auth/presentation/widgets/auth_gate.dart';

class EnhancedOrderHistoryScreen extends ConsumerStatefulWidget {
  static const routeName = '/enhanced-order-history';

  const EnhancedOrderHistoryScreen({super.key});

  @override
  ConsumerState<EnhancedOrderHistoryScreen> createState() => _EnhancedOrderHistoryScreenState();
}

class _EnhancedOrderHistoryScreenState extends ConsumerState<EnhancedOrderHistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedStatusFilter = 'All';
  String _selectedDateFilter = 'All Time';
  
  final List<String> _statusFilters = [
    'All',
    'Pending',
    'Processing',
    'Shipped',
    'Delivered',
    'Cancelled',
    'Returned',
  ];
  
  final List<String> _dateFilters = [
    'All Time',
    'Last 30 Days',
    'Last 3 Months',
    'Last 6 Months',
    'This Year',
  ];

  @override
  void initState() {
    super.initState();
    // Load orders when screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(orderProvider.notifier).fetchOrders();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<OrderModel> _filterOrders(List<OrderModel> orders) {
    var filteredOrders = orders;

    // Search filter
    if (_searchQuery.isNotEmpty) {
      filteredOrders = filteredOrders.where((order) {
        return order.id.toLowerCase().contains(_searchQuery.toLowerCase()) ||
               order.shortId.toLowerCase().contains(_searchQuery.toLowerCase()) ||
               order.orderItems.any((item) => 
                   item.name.toLowerCase().contains(_searchQuery.toLowerCase()));
      }).toList();
    }

    // Status filter
    if (_selectedStatusFilter != 'All') {
      filteredOrders = filteredOrders.where((order) {
        return order.statusText == _selectedStatusFilter;
      }).toList();
    }

    // Date filter
    if (_selectedDateFilter != 'All Time') {
      final now = DateTime.now();
      DateTime cutoffDate;
      
      switch (_selectedDateFilter) {
        case 'Last 30 Days':
          cutoffDate = now.subtract(const Duration(days: 30));
          break;
        case 'Last 3 Months':
          cutoffDate = DateTime(now.year, now.month - 3, now.day);
          break;
        case 'Last 6 Months':
          cutoffDate = DateTime(now.year, now.month - 6, now.day);
          break;
        case 'This Year':
          cutoffDate = DateTime(now.year, 1, 1);
          break;
        default:
          cutoffDate = DateTime(1970);
      }
      
      filteredOrders = filteredOrders.where((order) {
        return order.createdAt.isAfter(cutoffDate);
      }).toList();
    }

    // Sort by date (newest first)
    filteredOrders.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return filteredOrders;
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'delivered':
        return Colors.green;
      case 'shipped':
        return Colors.blue;
      case 'processing':
        return Colors.orange;
      case 'cancelled':
        return Colors.red;
      case 'returned':
      case 'return requested':
      case 'return approved':
        return Colors.purple;
      case 'pending':
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthGate(
      child: Scaffold(
        appBar: const CustomAppBar(
          title: 'Order History',
        ),
        body: Column(
          children: [
            _buildFiltersSection(),
            Expanded(
              child: _buildOrdersList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFiltersSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Search bar
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search by order ID or product name...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
              });
            },
          ),
          
          const SizedBox(height: 16),
          
          // Filter chips
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Status',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButton<String>(
                      value: _selectedStatusFilter,
                      isExpanded: true,
                      items: _statusFilters.map((status) {
                        return DropdownMenuItem(
                          value: status,
                          child: Text(status),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedStatusFilter = value!;
                        });
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Time Period',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButton<String>(
                      value: _selectedDateFilter,
                      isExpanded: true,
                      items: _dateFilters.map((filter) {
                        return DropdownMenuItem(
                          value: filter,
                          child: Text(filter),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedDateFilter = value!;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersList() {
    return Consumer(
      builder: (context, ref, child) {
        final orderState = ref.watch(orderProvider);
        
        if (orderState.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (orderState.error != null) {
          return _buildErrorView(orderState.error!);
        }
        
        final filteredOrders = _filterOrders(orderState.orders);
        
        if (filteredOrders.isEmpty) {
          return _buildEmptyView();
        }
        
        return RefreshIndicator(
          onRefresh: () async {
            await ref.read(orderProvider.notifier).fetchOrders();
          },
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: filteredOrders.length,
            itemBuilder: (context, index) {
              return _buildOrderCard(filteredOrders[index]);
            },
          ),
        );
      },
    );
  }

  Widget _buildOrderCard(OrderModel order) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () => _navigateToOrderDetails(order),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Order header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Order #${order.shortId}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  _buildStatusChip(order.statusText),
                ],
              ),
              
              const SizedBox(height: 12),
              
              // Order info row
              Row(
                children: [
                  Expanded(
                    child: _buildInfoColumn(
                      'Date',
                      order.formattedDate,
                      Icons.calendar_today,
                    ),
                  ),
                  Expanded(
                    child: _buildInfoColumn(
                      'Items',
                      '${order.orderItems.length} item${order.orderItems.length != 1 ? 's' : ''}',
                      Icons.shopping_bag,
                    ),
                  ),
                  Expanded(
                    child: _buildInfoColumn(
                      'Total',
                      order.formattedTotal,
                      Icons.attach_money,
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 12),
              
              // Order items preview
              _buildItemsPreview(order),
              
              // Action buttons
              if (order.canBeCancelled || order.canBeReturned)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (order.canBeCancelled)
                        TextButton.icon(
                          onPressed: () => _navigateToOrderDetails(order),
                          icon: const Icon(Icons.cancel, size: 16),
                          label: const Text('Cancel'),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.red,
                          ),
                        ),
                      if (order.canBeReturned)
                        TextButton.icon(
                          onPressed: () => _navigateToOrderDetails(order),
                          icon: const Icon(Icons.keyboard_return, size: 16),
                          label: const Text('Return'),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.orange,
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    final color = _getStatusColor(status);
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildInfoColumn(String label, String value, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: Colors.grey[600]),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildItemsPreview(OrderModel order) {
    final displayItems = order.orderItems.take(2).toList();
    final remainingCount = order.orderItems.length - displayItems.length;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...displayItems.map((item) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 4,
                decoration: const BoxDecoration(
                  color: Colors.grey,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${item.name} (x${item.qty})',
                  style: const TextStyle(fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '\$${item.total.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        )),
        if (remainingCount > 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                const SizedBox(width: 12),
                Text(
                  '+$remainingCount more item${remainingCount != 1 ? 's' : ''}',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildErrorView(String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.error_outline,
            color: Colors.red,
            size: 64,
          ),
          const SizedBox(height: 16),
          Text(
            'Error loading orders',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            error,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[600]),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              ref.read(orderProvider.notifier).fetchOrders();
            },
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.shopping_bag_outlined,
            color: Colors.grey,
            size: 64,
          ),
          const SizedBox(height: 16),
          Text(
            'No orders found',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery.isNotEmpty || _selectedStatusFilter != 'All' || _selectedDateFilter != 'All Time'
                ? 'Try adjusting your search or filters'
                : 'You haven\'t placed any orders yet',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[600]),
          ),
          const SizedBox(height: 24),
          if (_searchQuery.isNotEmpty || _selectedStatusFilter != 'All' || _selectedDateFilter != 'All Time')
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _searchController.clear();
                  _searchQuery = '';
                  _selectedStatusFilter = 'All';
                  _selectedDateFilter = 'All Time';
                });
              },
              child: const Text('Clear Filters'),
            ),
        ],
      ),
    );
  }

  void _navigateToOrderDetails(OrderModel order) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OrderDetailsScreen(orderId: order.id),
      ),
    );
  }
}