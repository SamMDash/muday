import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:shimmer/shimmer.dart';
import 'package:zemen/core/utils/app_logger.dart';

final logger = AppLogger.getModuleLogger('EnhancedImageViewer');

/// Professional Enhanced Image Viewer with advanced features
/// Supports zoom, pan, gallery navigation, and optimized loading
class EnhancedImageViewer extends StatefulWidget {
  final List<String> imageUrls;
  final int initialIndex;
  final String? heroTag;
  final Function(int)? onImageChanged;
  final bool showThumbnails;
  final bool enableZoom;
  final bool showImageCounter;
  final Color? backgroundColor;

  const EnhancedImageViewer({
    super.key,
    required this.imageUrls,
    this.initialIndex = 0,
    this.heroTag,
    this.onImageChanged,
    this.showThumbnails = true,
    this.enableZoom = true,
    this.showImageCounter = true,
    this.backgroundColor,
  });

  @override
  State<EnhancedImageViewer> createState() => _EnhancedImageViewerState();
}

class _EnhancedImageViewerState extends State<EnhancedImageViewer>
    with TickerProviderStateMixin {
  late PageController _pageController;
  late AnimationController _overlayController;
  late Animation<double> _overlayOpacity;
  
  int _currentIndex = 0;
  bool _showOverlay = true;
  bool _isLoading = true;
  
  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
    
    // Animation for overlay fade in/out
    _overlayController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _overlayOpacity = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _overlayController,
      curve: Curves.easeInOut,
    ));
    
    _overlayController.forward();
    
    // Auto-hide overlay after 3 seconds
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted && _showOverlay) {
        _toggleOverlay();
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _overlayController.dispose();
    super.dispose();
  }

  void _toggleOverlay() {
    setState(() {
      _showOverlay = !_showOverlay;
    });
    
    if (_showOverlay) {
      _overlayController.forward();
    } else {
      _overlayController.reverse();
    }
  }

  void _onImageChanged(int index) {
    setState(() {
      _currentIndex = index;
    });
    widget.onImageChanged?.call(index);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.imageUrls.isEmpty) {
      return _buildEmptyState();
    }

    return Scaffold(
      backgroundColor: widget.backgroundColor ?? Colors.black,
      body: GestureDetector(
        onTap: _toggleOverlay,
        child: Stack(
          children: [
            // Main image gallery
            _buildImageGallery(),
            
            // Overlay with controls
            if (_showOverlay) ...[
              _buildTopOverlay(),
              if (widget.showImageCounter) _buildImageCounter(),
              if (widget.showThumbnails && widget.imageUrls.length > 1) _buildThumbnailStrip(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildImageGallery() {
    return PhotoViewGallery.builder(
      scrollPhysics: const BouncingScrollPhysics(),
      builder: (BuildContext context, int index) {
        final imageUrl = widget.imageUrls[index];
        
        return PhotoViewGalleryPageOptions.customChild(
          child: _buildImageWithLoading(imageUrl, index),
          initialScale: PhotoViewComputedScale.contained,
          minScale: PhotoViewComputedScale.contained * 0.8,
          maxScale: PhotoViewComputedScale.covered * 4.0,
          heroAttributes: widget.heroTag != null 
              ? PhotoViewHeroAttributes(tag: '${widget.heroTag}_$index')
              : null,
          basePosition: Alignment.center,
        );
      },
      itemCount: widget.imageUrls.length,
      loadingBuilder: (context, event) => _buildLoadingIndicator(),
      backgroundDecoration: BoxDecoration(
        color: widget.backgroundColor ?? Colors.black,
      ),
      pageController: _pageController,
      onPageChanged: _onImageChanged,
      scrollDirection: Axis.horizontal,
    );
  }

  Widget _buildImageWithLoading(String imageUrl, int index) {
    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: BoxFit.contain,
      placeholder: (context, url) => _buildLoadingIndicator(),
      errorWidget: (context, url, error) => _buildErrorWidget(),
      fadeInDuration: const Duration(milliseconds: 300),
      fadeOutDuration: const Duration(milliseconds: 100),
      imageBuilder: (context, imageProvider) {
        return Container(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: imageProvider,
              fit: BoxFit.contain,
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopOverlay() {
    return AnimatedBuilder(
      animation: _overlayOpacity,
      builder: (context, child) {
        return Opacity(
          opacity: _overlayOpacity.value,
          child: Container(
            height: 100 + MediaQuery.of(context).padding.top,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(0.7),
                  Colors.transparent,
                ],
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Back button
                    _buildOverlayButton(
                      icon: Icons.arrow_back,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    
                    // Action buttons
                    Row(
                      children: [
                        // Download button
                        _buildOverlayButton(
                          icon: Icons.download_outlined,
                          onPressed: _downloadImage,
                        ),
                        const SizedBox(width: 8),
                        
                        // Share button
                        _buildOverlayButton(
                          icon: Icons.share_outlined,
                          onPressed: _shareImage,
                        ),
                        const SizedBox(width: 8),
                        
                        // More options
                        _buildOverlayButton(
                          icon: Icons.more_vert,
                          onPressed: _showMoreOptions,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildOverlayButton({
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        borderRadius: BorderRadius.circular(20),
      ),
      child: IconButton(
        icon: Icon(icon, color: Colors.white),
        onPressed: onPressed,
        padding: const EdgeInsets.all(8),
        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
      ),
    );
  }

  Widget _buildImageCounter() {
    if (widget.imageUrls.length <= 1) return const SizedBox.shrink();
    
    return AnimatedBuilder(
      animation: _overlayOpacity,
      builder: (context, child) {
        return Positioned(
          top: 120 + MediaQuery.of(context).padding.top,
          right: 16,
          child: Opacity(
            opacity: _overlayOpacity.value,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                '${_currentIndex + 1} / ${widget.imageUrls.length}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildThumbnailStrip() {
    return AnimatedBuilder(
      animation: _overlayOpacity,
      builder: (context, child) {
        return Positioned(
          bottom: 20 + MediaQuery.of(context).padding.bottom,
          left: 0,
          right: 0,
          child: Opacity(
            opacity: _overlayOpacity.value,
            child: Container(
              height: 80,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: widget.imageUrls.length,
                itemBuilder: (context, index) {
                  final isSelected = index == _currentIndex;
                  
                  return GestureDetector(
                    onTap: () {
                      _pageController.animateToPage(
                        index,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      );
                    },
                    child: Container(
                      width: 80,
                      height: 80,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSelected ? Colors.white : Colors.transparent,
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: CachedNetworkImage(
                          imageUrl: widget.imageUrls[index],
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: Colors.grey[800],
                            child: const Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              ),
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: Colors.grey[800],
                            child: const Icon(
                              Icons.broken_image,
                              color: Colors.white54,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLoadingIndicator() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                valueColor: AlwaysStoppedAnimation<Color>(
                  Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Loading image...',
              style: TextStyle(
                color: Colors.white.withOpacity(0.8),
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 48,
              color: Colors.white.withOpacity(0.6),
            ),
            const SizedBox(height: 16),
            Text(
              'Failed to load image',
              style: TextStyle(
                color: Colors.white.withOpacity(0.8),
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                setState(() {}); // Trigger rebuild to retry
              },
              child: const Text(
                'Retry',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.image_not_supported_outlined,
              size: 64,
              color: Colors.white.withOpacity(0.6),
            ),
            const SizedBox(height: 16),
            Text(
              'No images available',
              style: TextStyle(
                color: Colors.white.withOpacity(0.8),
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 20),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'Go Back',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _downloadImage() {
    // Implement image download functionality
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Download functionality will be implemented'),
        backgroundColor: Colors.blue,
      ),
    );
  }

  void _shareImage() {
    if (widget.imageUrls.isNotEmpty) {
      final currentImageUrl = widget.imageUrls[_currentIndex];
      // Implement image sharing
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Sharing: ${currentImageUrl.split('/').last}'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _showMoreOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildMoreOptionsSheet(),
    );
  }

  Widget _buildMoreOptionsSheet() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.zoom_in),
            title: const Text('Zoom Controls'),
            subtitle: const Text('Pinch to zoom, double-tap to fit'),
            onTap: () {
              Navigator.pop(context);
              _showZoomInstructions();
            },
          ),
          ListTile(
            leading: const Icon(Icons.fullscreen),
            title: const Text('Fullscreen Mode'),
            subtitle: const Text('Hide all overlays'),
            onTap: () {
              Navigator.pop(context);
              setState(() {
                _showOverlay = false;
                _overlayController.reverse();
              });
            },
          ),
          ListTile(
            leading: const Icon(Icons.image),
            title: const Text('Image Details'),
            subtitle: Text('Image ${_currentIndex + 1} of ${widget.imageUrls.length}'),
            onTap: () {
              Navigator.pop(context);
              _showImageDetails();
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  void _showZoomInstructions() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Zoom Controls'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('• Pinch to zoom in/out'),
            Text('• Double-tap to fit image'),
            Text('• Drag to pan when zoomed'),
            Text('• Tap to show/hide controls'),
            Text('• Swipe left/right to navigate'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  void _showImageDetails() {
    final currentImageUrl = widget.imageUrls[_currentIndex];
    final fileName = currentImageUrl.split('/').last;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Image Details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Image: ${_currentIndex + 1} of ${widget.imageUrls.length}'),
            const SizedBox(height: 8),
            Text('Name: $fileName'),
            const SizedBox(height: 8),
            Text('URL: $currentImageUrl'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

/// Compact Image Carousel for product detail pages
class ProductImageCarousel extends StatefulWidget {
  final List<String> imageUrls;
  final double height;
  final Function(int)? onImageTapped;
  final bool showIndicators;
  final String? heroTag;

  const ProductImageCarousel({
    super.key,
    required this.imageUrls,
    this.height = 300,
    this.onImageTapped,
    this.showIndicators = true,
    this.heroTag,
  });

  @override
  State<ProductImageCarousel> createState() => _ProductImageCarouselState();
}

class _ProductImageCarouselState extends State<ProductImageCarousel> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    if (widget.imageUrls.isEmpty) {
      return _buildPlaceholder();
    }

    return Container(
      height: widget.height,
      child: Stack(
        children: [
          // Main carousel
          PageView.builder(
            itemCount: widget.imageUrls.length,
            onPageChanged: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            itemBuilder: (context, index) {
              return GestureDetector(
                onTap: () {
                  widget.onImageTapped?.call(index);
                  
                  // Open fullscreen gallery
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => EnhancedImageViewer(
                        imageUrls: widget.imageUrls,
                        initialIndex: index,
                        heroTag: widget.heroTag,
                      ),
                    ),
                  );
                },
                child: Hero(
                  tag: widget.heroTag != null ? '${widget.heroTag}_$index' : 'image_$index',
                  child: CachedNetworkImage(
                    imageUrl: widget.imageUrls[index],
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: widget.height,
                    placeholder: (context, url) => _buildImagePlaceholder(),
                    errorWidget: (context, url, error) => _buildErrorPlaceholder(),
                  ),
                ),
              );
            },
          ),
          
          // Zoom icon overlay
          Positioned(
            top: 12,
            right: 12,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.5),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.zoom_in,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
          
          // Indicators
          if (widget.showIndicators && widget.imageUrls.length > 1)
            Positioned(
              bottom: 12,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  widget.imageUrls.length,
                  (index) => Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _currentIndex == index
                          ? Colors.white
                          : Colors.white.withOpacity(0.4),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 2,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      height: widget.height,
      color: Colors.grey[200],
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.image_outlined,
              size: 48,
              color: Colors.grey,
            ),
            SizedBox(height: 8),
            Text(
              'No images available',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePlaceholder() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Container(
        width: double.infinity,
        height: widget.height,
        color: Colors.white,
      ),
    );
  }

  Widget _buildErrorPlaceholder() {
    return Container(
      width: double.infinity,
      height: widget.height,
      color: Colors.grey[200],
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.broken_image_outlined,
              size: 48,
              color: Colors.grey,
            ),
            SizedBox(height: 8),
            Text(
              'Failed to load image',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}