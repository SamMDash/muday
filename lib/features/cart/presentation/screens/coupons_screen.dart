import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/models/coupon.dart';
import '../../../core/services/coupon_service.dart';

class CouponsScreen extends StatefulWidget {
  const CouponsScreen({super.key});

  @override
  State<CouponsScreen> createState() => _CouponsScreenState();
}

class _CouponsScreenState extends State<CouponsScreen> with TickerProviderStateMixin {
  final CouponService _couponService = CouponService();
  late TabController _tabController;
  final TextEditingController _codeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _couponService.initialize();
    _couponService.addListener(_onCouponServiceChanged);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _codeController.dispose();
    _couponService.removeListener(_onCouponServiceChanged);
    super.dispose();
  }

  void _onCouponServiceChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Coupons & Offers'),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Theme.of(context).primaryColor,
          unselectedLabelColor: Colors.grey,
          indicatorColor: Theme.of(context).primaryColor,
          tabs: const [
            Tab(text: 'Available'),
            Tab(text: 'My Coupons'),
            Tab(text: 'Expired'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Add coupon section
          _buildAddCouponSection(),
          
          // Tabs content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildAvailableCoupons(),
                _buildMyCoupons(),
                _buildExpiredCoupons(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddCouponSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        border: Border(
          bottom: BorderSide(color: Colors.grey[200]!),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Have a coupon code?',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _codeController,
                  decoration: InputDecoration(
                    hintText: 'Enter coupon code',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Theme.of(context).primaryColor),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  textCapitalization: TextCapitalization.characters,
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: _addCoupon,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Add'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _addCoupon() async {
    if (_codeController.text.trim().isEmpty) return;

    final success = await _couponService.addCouponToUser(_codeController.text.trim());
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success 
              ? 'Coupon added successfully!' 
              : 'Invalid or expired coupon code'),
          backgroundColor: success ? Colors.green : Colors.red,
        ),
      );
      
      if (success) {
        _codeController.clear();
        _tabController.animateTo(1); // Switch to "My Coupons" tab
      }
    }
  }

  Widget _buildAvailableCoupons() {
    final availableCoupons = _couponService.getValidCouponsForUser(false);
    
    if (availableCoupons.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.local_offer, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No coupons available',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: Colors.grey,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Check back later for new offers!',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: availableCoupons.length,
      itemBuilder: (context, index) {
        final coupon = availableCoupons[index];
        return _buildCouponCard(coupon, showAddButton: true);
      },
    );
  }

  Widget _buildMyCoupons() {
    final myCoupons = _couponService.getUserAvailableCoupons();
    
    if (myCoupons.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.wallet, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No coupons in your wallet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: Colors.grey,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Add coupon codes to save on your orders!',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: myCoupons.length,
      itemBuilder: (context, index) {
        final coupon = myCoupons[index];
        return _buildCouponCard(coupon, showRemoveButton: true);
      },
    );
  }

  Widget _buildExpiredCoupons() {
    final expiredCoupons = _couponService.availableCoupons
        .where((coupon) => !coupon.isValid)
        .toList();
    
    if (expiredCoupons.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No expired coupons',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: expiredCoupons.length,
      itemBuilder: (context, index) {
        final coupon = expiredCoupons[index];
        return _buildCouponCard(coupon, isExpired: true);
      },
    );
  }

  Widget _buildCouponCard(
    Coupon coupon, {
    bool showAddButton = false,
    bool showRemoveButton = false,
    bool isExpired = false,
  }) {
    final isExpiringSoon = coupon.isExpiringSoon && !isExpired;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isExpired 
              ? Colors.grey[300]! 
              : isExpiringSoon
                  ? Colors.orange[300]!
                  : Theme.of(context).primaryColor.withOpacity(0.3),
        ),
        color: isExpired ? Colors.grey[50] : Colors.white,
      ),
      child: Stack(
        children: [
          // Coupon content
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Discount badge
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: isExpired
                        ? Colors.grey[400]
                        : Theme.of(context).primaryColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          coupon.discountText.split(' ')[0],
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (coupon.discountText.split(' ').length > 1)
                          Text(
                            coupon.discountText.split(' ')[1],
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(width: 16),
                
                // Coupon details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        coupon.title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: isExpired ? Colors.grey : Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        coupon.description,
                        style: TextStyle(
                          fontSize: 14,
                          color: isExpired ? Colors.grey : Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 8),
                      
                      // Coupon code
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isExpired ? Colors.grey[200] : Colors.grey[100],
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: isExpired ? Colors.grey[400]! : Colors.grey[300]!,
                            style: BorderStyle.solid,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              coupon.code,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                fontFamily: 'monospace',
                                color: isExpired ? Colors.grey : Colors.black87,
                              ),
                            ),
                            if (!isExpired) ...[
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () {
                                  Clipboard.setData(ClipboardData(text: coupon.code));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Coupon code copied!'),
                                      duration: Duration(seconds: 1),
                                    ),
                                  );
                                },
                                child: Icon(
                                  Icons.copy,
                                  size: 14,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      
                      const SizedBox(height: 8),
                      
                      // Expiry info
                      if (coupon.expiryDate != null)
                        Row(
                          children: [
                            Icon(
                              Icons.schedule,
                              size: 14,
                              color: isExpiringSoon ? Colors.orange : Colors.grey,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isExpired
                                  ? 'Expired'
                                  : 'Expires ${_formatDate(coupon.expiryDate!)}',
                              style: TextStyle(
                                fontSize: 12,
                                color: isExpired
                                    ? Colors.grey
                                    : isExpiringSoon
                                        ? Colors.orange
                                        : Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      
                      // Minimum order info
                      if (coupon.minimumOrderAmount != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Min. order: \$${coupon.minimumOrderAmount!.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // Action buttons
          if (showAddButton && !isExpired)
            Positioned(
              top: 12,
              right: 12,
              child: IconButton(
                onPressed: () async {
                  final success = await _couponService.addCouponToUser(coupon.code);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(success 
                            ? 'Coupon added to your wallet!' 
                            : 'Failed to add coupon'),
                        backgroundColor: success ? Colors.green : Colors.red,
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.add_circle, color: Colors.green),
              ),
            ),
          
          if (showRemoveButton)
            Positioned(
              top: 12,
              right: 12,
              child: IconButton(
                onPressed: () async {
                  await _couponService.removeCouponFromUser(coupon.code);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Coupon removed from your wallet'),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.remove_circle, color: Colors.red),
              ),
            ),
          
          // Expiring soon badge
          if (isExpiringSoon)
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: Colors.orange,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Expiring Soon',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = date.difference(now);
    
    if (difference.inDays > 7) {
      return '${date.day}/${date.month}/${date.year}';
    } else if (difference.inDays > 0) {
      return 'in ${difference.inDays} days';
    } else if (difference.inHours > 0) {
      return 'in ${difference.inHours} hours';
    } else {
      return 'soon';
    }
  }
}