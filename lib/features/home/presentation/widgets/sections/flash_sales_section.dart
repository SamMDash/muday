import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/shared/services/logger_service.dart';
import 'package:zemen/features/products/presentation/providers/product_provider.dart';
import 'package:zemen/features/products/presentation/widgets/product_card.dart';

/// FlashSalesSection displays limited-time deals with countdown timer
class FlashSalesSection extends ConsumerStatefulWidget {
  const FlashSalesSection({super.key});

  @override
  ConsumerState<FlashSalesSection> createState() => _FlashSalesSectionState();
}

class _FlashSalesSectionState extends ConsumerState<FlashSalesSection> {
  Timer? _countdownTimer;
  Duration _timeRemaining = const Duration(hours: 2, minutes: 30);

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          if (_timeRemaining.inSeconds > 0) {
            _timeRemaining = _timeRemaining - const Duration(seconds: 1);
          } else {
            timer.cancel();
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final productState = ref.watch(productProvider);
    final flashSaleProducts =
        productState.products
            .where((product) => (product.discount ?? 0) >= 50)
            .take(6)
            .toList();

    if (flashSaleProducts.isEmpty) {
      return const SizedBox.shrink();
    }

    final isMobile = AppDesignSystem.isMobile(context);

    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: AppDesignSystem.getResponsiveValue(
          context,
          mobile: AppDesignSystem.spaceLG,
          tablet: AppDesignSystem.spaceXL,
          desktop: AppDesignSystem.space2XL,
        ),
        vertical: AppDesignSystem.spaceMD,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with countdown
          _buildHeader(context, isMobile),

          SizedBox(height: AppDesignSystem.spaceMD),

          // Products grid
          _buildProductsGrid(context, flashSaleProducts, isMobile),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool isMobile) {
    return Row(
      children: [
        // Title and subtitle
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(AppDesignSystem.spaceXS),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(
                        AppDesignSystem.radiusSM,
                      ),
                    ),
                    child: Icon(
                      Icons.flash_on,
                      size: 16,
                      color: AppDesignSystem.error,
                    ),
                  ),
                  SizedBox(width: AppDesignSystem.spaceXS),
                  Text(
                    'FLASH SALE',
                    style: AppDesignSystem.labelLarge.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppDesignSystem.error,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              SizedBox(height: AppDesignSystem.spaceXS),
              Text(
                'Limited time offers - up to 70% off!',
                style: AppDesignSystem.bodySmall.copyWith(
                  color: AppDesignSystem.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),

        // Countdown timer
        _buildCountdownTimer(context, isMobile),
      ],
    );
  }

  Widget _buildCountdownTimer(BuildContext context, bool isMobile) {
    final hours = _timeRemaining.inHours.toString().padLeft(2, '0');
    final minutes = (_timeRemaining.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (_timeRemaining.inSeconds % 60).toString().padLeft(2, '0');

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppDesignSystem.spaceMD,
        vertical: AppDesignSystem.spaceSM,
      ),
      decoration: BoxDecoration(
        color: AppDesignSystem.errorContainer,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
        border: Border.all(color: AppDesignSystem.error.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.timer, size: 16, color: AppDesignSystem.error),
          SizedBox(width: AppDesignSystem.spaceXS),
          Text(
            '$hours:$minutes:$seconds',
            style: AppDesignSystem.bodySmall.copyWith(
              fontWeight: FontWeight.w600,
              color: AppDesignSystem.error,
              fontFeatures: [const FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductsGrid(
    BuildContext context,
    List<dynamic> products,
    bool isMobile,
  ) {
    final crossAxisCount = isMobile ? 2 : 3;
    final spacing = AppDesignSystem.spaceSM;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: spacing,
        mainAxisSpacing: spacing,
        childAspectRatio:
            0.6, // Reduced to match product grid for consistent card heights
      ),
      itemCount: products.length,
      itemBuilder: (context, index) {
        return _buildProductCard(context, products[index], isMobile);
      },
    );
  }

  Widget _buildProductCard(
    BuildContext context,
    dynamic product,
    bool isMobile,
  ) {
    return Stack(
      children: [
        // Use ProductCard as the base
        ProductCard.fromProduct(
          product: product,
          onPress: () {
            try {
              context.go('/product/${product.id}');
            } catch (e, stack) {
              LoggerService.logError(
                'FlashSalesSection: Error navigating to product',
                error: e,
                stackTrace: stack,
              );
            }
          },
          showTrustIndicators: false,
          showSellerInfo: false,
        ),

        // Limited stock indicator overlay
        Positioned(
          top: AppDesignSystem.spaceXS,
          right: AppDesignSystem.spaceXS,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: AppDesignSystem.spaceXS,
              vertical: 2,
            ),
            decoration: BoxDecoration(
              color: AppDesignSystem.warning.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
            ),
            child: Text(
              'Limited',
              style: AppDesignSystem.bodySmall.copyWith(
                fontWeight: FontWeight.w600,
                color: AppDesignSystem.onWarning,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
