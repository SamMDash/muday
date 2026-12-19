import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/orders/presentation/screens/order_details_screen.dart';
import 'package:zemen/shared/widgets/app_bar_widget.dart';
import 'package:lottie/lottie.dart';
import 'package:zemen/features/orders/presentation/providers/order_provider.dart';
import 'package:zemen/features/shell/presentation/screens/tabs_screen.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

class OrderSuccessScreen extends ConsumerStatefulWidget {
  static const routeName = '/order-success';
  final String? orderId;

  const OrderSuccessScreen({super.key, this.orderId});

  @override
  ConsumerState<OrderSuccessScreen> createState() => _OrderSuccessScreenState();
}

class _OrderSuccessScreenState extends ConsumerState<OrderSuccessScreen> {
  bool _isLoading = true;
  String _orderId = '';
  String? _orderNumber;
  String? _errorMessage;
  bool _hasStartedLoad = false;

  @override
  void initState() {
    super.initState();

    // Initialize with the provided orderId if available
    if (widget.orderId != null) {
      _orderId = widget.orderId!;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // If orderId wasn't provided as a parameter, check route arguments
    if (_orderId.isEmpty) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args != null && args is String) {
        _orderId = args;
      }
    }

    if (_orderId.isNotEmpty && !_hasStartedLoad) {
      _hasStartedLoad = true;
      _loadOrderDetails();
    } else if (_orderId.isEmpty) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Order information not available.';
      });
    }
  }

  Future<void> _loadOrderDetails() async {
    try {
      final orderNotifier = ref.read(orderProvider.notifier);

      final order = await orderNotifier.getOrderDetails(_orderId);

      if (!mounted) return;
      if (order != null) {
        setState(() {
          _orderNumber = order.id;
          _isLoading = false;
        });
      } else {
        final errorMessage = ref.read(orderProvider).error;
        setState(() {
          _isLoading = false;
          _errorMessage = errorMessage ?? 'Failed to load order details.';
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'An error occurred: $error';
      });
    }
  }

  void _viewOrderDetails() {
    Navigator.of(
      context,
    ).pushReplacementNamed(OrderDetailsScreen.routeName, arguments: _orderId);
  }

  void _continueShopping() {
    Navigator.of(context).popUntil((route) => route.isFirst);

    // Navigate to the home tab (index 0)
    TabsScreen.navigateToTab(context, 0);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Prevent back button from going back to checkout
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _continueShopping();
        }
        return;
      },
      child: Scaffold(
        appBar: const CustomAppBar(
          title: 'Order Confirmation',
          showBackButton: false,
        ),
        body:
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                ? _buildErrorView()
                : _buildSuccessView(),
      ),
    );
  }

  Widget _buildSuccessView() {
    final isDesktop = WebLayout.isDesktopWeb(context);

    final contentCard = Container(
      padding: EdgeInsets.all(isDesktop ? 40.0 : 24.0),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(isDesktop ? 22 : 18),
        border: Border.all(
          color: AppDesignSystem.border.withValues(alpha: 0.75),
        ),
        boxShadow: [
          BoxShadow(
            color: AppDesignSystem.shadow.withValues(alpha: isDesktop ? 0.12 : 0.07),
            blurRadius: isDesktop ? 24 : 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          LottieBuilder.network(
            'https://assets10.lottiefiles.com/packages/lf20_xlkxtmul.json',
            width: 180,
            height: 180,
            repeat: false,
            errorBuilder: (context, error, stackTrace) {
              return const Icon(
                Icons.check_circle,
                color: AppDesignSystem.secondary,
                size: 100,
              );
            },
          ),
          const SizedBox(height: 24),
          Text(
            'Thank you for your order!',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Text(
            'Your order #${_orderNumber?.substring(0, Math.min(8, _orderNumber?.length ?? 0)).toUpperCase()} has been placed successfully.',
            style: const TextStyle(fontSize: 16),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Your order details and current payment status are available in your account.',
            style: TextStyle(fontSize: 14, color: AppDesignSystem.onSurfaceSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 36),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _viewOrderDetails,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(
                  'View Order Details',
                  style: TextStyle(fontSize: 16, color: AppDesignSystem.heading, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton(
                onPressed: _continueShopping,
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(
                  'Continue Shopping',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    if (isDesktop) {
      return SingleChildScrollView(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.getResponsivePadding(context).left, vertical: 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: contentCard,
                ),
              ),
            ),
            const WebFooter(),
          ],
        ),
      );
    }

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: contentCard,
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, color: AppDesignSystem.error, size: 80),
            const SizedBox(height: 24),
            Text(
              'Something went wrong',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              _errorMessage ?? 'Failed to load order information.',
              style: const TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 36),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _continueShopping,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                ),
                child: Text(
                  'Return to Home',
                  style: TextStyle(fontSize: 16, color: AppDesignSystem.heading), // Dark text on gold
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Add missing Math utility for min operation
class Math {
  static int min(int a, int b) => a < b ? a : b;
}
