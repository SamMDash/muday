import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zemen/core/utils/responsive_layout.dart';

class FashionProductCard extends StatefulWidget {
  final String name;
  final double price;
  final String imageUrl;
  final double discount;
  final bool isNew;
  final bool isWishlisted;
  final VoidCallback onTap;
  final VoidCallback onFavorite;
  final VoidCallback onAddToCart;
  final List<String>? colors;

  const FashionProductCard({
    super.key,
    required this.name,
    required this.price,
    required this.imageUrl,
    this.discount = 0,
    this.isNew = false,
    this.isWishlisted = false,
    required this.onTap,
    required this.onFavorite,
    required this.onAddToCart,
    this.colors,
  });

  @override
  State<FashionProductCard> createState() => _FashionProductCardState();
}

class _FashionProductCardState extends State<FashionProductCard> with SingleTickerProviderStateMixin {
  bool _isHovered = false;
  bool _isImageLoaded = false;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;
  
  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _scaleAnimation = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic)
    );
    
    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut)
    );
    
    // Automatically start the animation after a brief delay
    Future.delayed(Duration(milliseconds: 100), () {
      _animationController.forward();
    });
  }
  
  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // Helper method to convert color name to Color object
  Color _getColorFromName(String colorName) {
    switch (colorName.toLowerCase()) {
      case 'black':
        return Colors.black;
      case 'white':
        return Colors.white;
      case 'blue':
        return Colors.blue;
      case 'brown':
        return Colors.brown;
      case 'red':
        return Colors.red;
      case 'grey':
      case 'gray':
        return Colors.grey;
      case 'green':
        return Colors.green;
      case 'purple':
        return Colors.purple;
      case 'pink':
        return Colors.pink;
      case 'yellow':
        return Colors.yellow;
      case 'orange':
        return Colors.orange;
      default:
        return Colors.transparent;
    }
  }
  
  void _handleAddToCart() {
    HapticFeedback.mediumImpact();
    widget.onAddToCart();
  }
  
  void _handleFavorite() {
    HapticFeedback.lightImpact();
    widget.onFavorite();
  }
  
  void _handleTap() {
    HapticFeedback.selectionClick();
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final hasDiscount = widget.discount > 0;

    // Get device type for responsive adjustments
    final isMobile = context.isMobile;
    final isTablet = context.isTablet;

    // Adjust sizes based on device type
    final badgeFontSize = isMobile ? 12.0 : (isTablet ? 14.0 : 16.0);
    final buttonSize = isMobile ? 40.0 : (isTablet ? 44.0 : 48.0);
    final buttonIconSize = isMobile ? 20.0 : (isTablet ? 22.0 : 24.0);
    final nameFontSize = isMobile ? 16.0 : (isTablet ? 18.0 : 20.0);
    final priceFontSize = isMobile ? 18.0 : (isTablet ? 20.0 : 22.0);
    final colorCircleSize = isMobile ? 20.0 : (isTablet ? 22.0 : 24.0);
    final padding = isMobile ? 12.0 : (isTablet ? 14.0 : 16.0);

    // Calculate image height to ensure the card fits within constraints
    final estimatedCardHeight = isMobile ? 300.0 : (isTablet ? 350.0 : 400.0);
    final detailsHeight = isMobile ? 90.0 : (isTablet ? 100.0 : 110.0);
    final imageHeight = estimatedCardHeight - detailsHeight - 16.0;

    // Show action buttons always on mobile or when hovered on web/desktop
    final showActionButtons = isMobile || _isHovered;

    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Opacity(
          opacity: _opacityAnimation.value,
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: child,
          ),
        );
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          return MouseRegion(
            onEnter: (_) => setState(() => _isHovered = true),
            onExit: (_) => setState(() => _isHovered = false),
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: _handleTap,
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: constraints.maxHeight,
                  maxWidth: constraints.maxWidth,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(_isHovered ? 30 : 10),
                      blurRadius: _isHovered ? 12 : 6,
                      offset: _isHovered ? const Offset(0, 4) : const Offset(0, 2),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Flexible(
                      child: Stack(
                        fit: StackFit.passthrough,
                        children: [
                          SizedBox(
                            height: imageHeight,
                            width: double.infinity,
                            child: Stack(
                              children: [
                                Container(
                                  color: Colors.grey.shade100,
                                ),
                                AnimatedOpacity(
                                  opacity: _isImageLoaded ? 1.0 : 0.0,
                                  duration: Duration(milliseconds: 300),
                                  child: Hero(
                                    tag: 'product_${widget.name.hashCode}',
                                    child: AnimatedScale(
                                      scale: _isHovered ? 1.08 : 1.0,
                                      duration: Duration(milliseconds: 300),
                                      child: Image.network(
                                        widget.imageUrl,
                                        fit: BoxFit.cover,
                                        loadingBuilder: (context, child, loadingProgress) {
                                          if (loadingProgress == null) {
                                            WidgetsBinding.instance.addPostFrameCallback((_) {
                                              if (!_isImageLoaded) {
                                                setState(() {
                                                  _isImageLoaded = true;
                                                });
                                              }
                                            });
                                            return child;
                                          }
                                          return Center(
                                            child: CircularProgressIndicator(
                                              value: loadingProgress.expectedTotalBytes != null
                                                ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                                : null,
                                              strokeWidth: 2,
                                              valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                                            ),
                                          );
                                        },
                                        errorBuilder: (context, error, stackTrace) => Container(
                                          color: Colors.grey.shade200,
                                          child: Center(
                                            child: Icon(
                                              Icons.broken_image_outlined,
                                              color: Colors.grey.shade400,
                                              size: isMobile ? 28 : (isTablet ? 32 : 36),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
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
        },
      ),
    );
  }
  
  Widget _buildColorCircle(Color color, double size) {
    return Container(
      width: size,
      height: size,
      margin: EdgeInsets.only(left: 4),
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(
          color: color == Colors.white ? Colors.grey.shade300 : Colors.transparent,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
    );
  }
}