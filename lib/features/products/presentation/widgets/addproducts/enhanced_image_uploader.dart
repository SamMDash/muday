import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/design/app_design_system.dart';

class ProductImageEntry {
  const ProductImageEntry.remote(this.url) : file = null;
  const ProductImageEntry.local(this.file) : url = null;
  final String? url;
  final XFile? file;
  bool get isRemote => url != null;
}

/// Enhanced image upload widget with drag-drop, reordering, and better preview
class EnhancedImageUploader extends ConsumerStatefulWidget {
  final List<ProductImageEntry> images;
  final Function(List<ProductImageEntry>) onImagesChanged;
  final String title;
  final int maxImages;
  final bool allowMultiple;
  final Function(List<XFile>)? onImagesPicked;

  const EnhancedImageUploader({
    super.key,
    required this.images,
    required this.onImagesChanged,
    this.title = 'Product Images',
    this.maxImages = 8,
    this.allowMultiple = true,
    this.onImagesPicked,
  });

  @override
  ConsumerState<EnhancedImageUploader> createState() =>
      _EnhancedImageUploaderState();
}

class _EnhancedImageUploaderState extends ConsumerState<EnhancedImageUploader> {
  late List<ProductImageEntry> _images;

  @override
  void initState() {
    super.initState();
    _images = List.from(widget.images);
  }

  @override
  void didUpdateWidget(EnhancedImageUploader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.images != widget.images) {
      _images = List.from(widget.images);
    }
  }

  Future<void> _pickImages() async {
    try {
      final picker = ImagePicker();

      List<XFile> picked = [];

      if (widget.allowMultiple) {
        picked = await picker.pickMultiImage(
          maxWidth: 1920,
          maxHeight: 1920,
          imageQuality: 85,
        );
      } else {
        final image = await picker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 1920,
          maxHeight: 1920,
          imageQuality: 85,
        );
        if (image != null) {
          picked = [image];
        }
      }

      if (picked.isNotEmpty) {
        final remaining = widget.maxImages - _images.length;
        if (remaining <= 0) return;
        if (picked.length > remaining && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('You can add only $remaining more photo(s). The product limit is ${widget.maxImages}.')),
          );
        }
        final accepted = picked.take(remaining).toList();
        setState(() {
          _images.addAll(accepted.map(ProductImageEntry.local));
        });
        widget.onImagesChanged(_images);
        widget.onImagesPicked?.call(accepted);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error picking images: $e')));
      }
    }
  }

  void _removeImage(int index) {
    setState(() {
      _images.removeAt(index);
    });
    widget.onImagesChanged(_images);
  }

  void _reorderImages(int oldIndex, int newIndex) {
    setState(() {
      if (newIndex > oldIndex) {
        newIndex -= 1;
      }
      final item = _images.removeAt(oldIndex);
      _images.insert(newIndex, item);
    });
    widget.onImagesChanged(_images);
  }

  @override
  Widget build(BuildContext context) {
    final canAddMore = _images.length < widget.maxImages;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header with title and image count
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Text(
                  widget.title,
                  style: AppDesignSystem.bodyLarge.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(width: 8),
                if (_images.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${_images.length}/${widget.maxImages}',
                      style: AppDesignSystem.bodySmall.copyWith(
                        color: AppDesignSystem.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            if (canAddMore)
              TextButton.icon(
                onPressed: _pickImages,
                icon: const Icon(Icons.add_photo_alternate, size: 18),
                label: const Text('Add Images'),
              ),
          ],
        ),
        const SizedBox(height: 12),

        // Empty state
        if (_images.isEmpty)
          _buildEmptyState(canAddMore)
        else
          // Image grid with drag-to-reorder
          GridView.count(
            crossAxisCount: _getGridCrossAxisCount(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (int i = 0; i < _images.length; i++)
                _buildDraggableImageTile(i),
            ],
          ),

        // Add more button when space available
        if (canAddMore && _images.isNotEmpty) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _pickImages,
              icon: const Icon(Icons.add_photo_alternate),
              label: const Text('Add More Images'),
            ),
          ),
        ],

        // Info text
        if (_images.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              'Drag images to reorder • Tap X to remove',
              style: AppDesignSystem.bodySmall.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildEmptyState(bool canAddMore) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppDesignSystem.surfaceContainer,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppDesignSystem.outlineVariant,
          width: 2,
          style: BorderStyle.solid,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.image_not_supported_outlined,
            size: 48,
            color: AppDesignSystem.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            'No images added',
            style: AppDesignSystem.bodyLarge.copyWith(
              color: AppDesignSystem.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add at least one product image to continue',
            style: AppDesignSystem.bodySmall.copyWith(color: AppDesignSystem.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
          if (canAddMore) ...[
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _pickImages,
              icon: const Icon(Icons.add_photo_alternate),
              label: const Text('Select Images'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDraggableImageTile(int index) {
    return LongPressDraggable<int>(
      data: index,
      feedback: _buildImagePreview(index, size: 150),
      childWhenDragging: Opacity(opacity: 0.3, child: _buildImageTile(index)),
      child: DragTarget<int>(
        onAcceptWithDetails: (details) {
          _reorderImages(details.data, index);
        },
        builder: (context, acceptedFiles, rejectedFiles) {
          return _buildImageTile(index);
        },
      ),
    );
  }

  Widget _buildImagePreview(int index, {double size = 100}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: _images[index].isRemote
          ? Image.network(_images[index].url!, width: size, height: size, fit: BoxFit.cover)
          : FutureBuilder<Uint8List>(
        future: _images[index].file!.readAsBytes(),
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            return Image.memory(
              snapshot.data!,
              width: size,
              height: size,
              fit: BoxFit.cover,
            );
          }
          return Container(
            width: size,
            height: size,
            color: AppDesignSystem.surfaceContainerHigh,
            child: const Center(child: CircularProgressIndicator()),
          );
        },
      ),
    );
  }

  Widget _buildImageTile(int index) {
    return Material(
      key: ValueKey(index),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Image preview supports both saved remote photos and new local files.
            if (_images[index].isRemote)
              Image.network(
                _images[index].url!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: AppDesignSystem.surfaceContainerHigh,
                  child: const Center(child: Icon(Icons.error_outline)),
                ),
              )
            else
              FutureBuilder<Uint8List>(
                future: _images[index].file!.readAsBytes(),
                builder: (context, snapshot) {
                  if (snapshot.hasData) {
                    return Image.memory(snapshot.data!, fit: BoxFit.cover);
                  } else if (snapshot.hasError) {
                    return Container(
                      color: AppDesignSystem.surfaceContainerHigh,
                      child: const Center(child: Icon(Icons.error_outline)),
                    );
                  }
                  return Container(
                    color: AppDesignSystem.surfaceContainer,
                    child: const Center(child: CircularProgressIndicator()),
                  );
                },
              ),

            // Overlay with controls
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.3),
                  ],
                ),
              ),
            ),

            // Image index badge
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            // Remove button
            Positioned(
              top: 8,
              right: 8,
              child: GestureDetector(
                onTap: () => _removeImage(index),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppDesignSystem.error,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.close, color: Colors.white, size: 18),
                ),
              ),
            ),

            // Drag handle indicator
            Positioned(
              bottom: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppDesignSystem.heading,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.drag_handle,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  int _getGridCrossAxisCount() {
    final width = MediaQuery.of(context).size.width;
    if (width > 1200) {
      return 6;
    } else if (width > 800) {
      return 4;
    } else if (width > 600) {
      return 3;
    }
    return 2;
  }
}

/// Improved variant image section builder utility
final enhancedImageUploaderProvider = Provider<String>((ref) {
  return 'enhanced_image_uploader';
});
