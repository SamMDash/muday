import 'package:flutter/material.dart';
import '../../core/design/app_design_system.dart';

/// AppImage centralizes image loading logic for the app.
///
/// Behavior:
/// - If [source] looks like a local asset (starts with '' or does not
///   start with 'http'/'https'), it delegates to [FlexibleAssetImage].
/// - Otherwise it treats [source] as a network URL and uses
///   [CachedNetworkImage].
class AppImage extends StatefulWidget {
  final String source;
  final BoxFit fit;
  final Widget? fallback;
  final double? width;
  final double? height;
  final String? semanticLabel;

  const AppImage({
    super.key,
    required this.source,
    this.fit = BoxFit.cover,
    this.fallback,
    this.width,
    this.height,
    this.semanticLabel,
  });

  @override
  State<AppImage> createState() => _AppImageState();
}

class _AppImageState extends State<AppImage> {
  late String _currentSource;
  bool _triedAlternate = false;

  bool _isNetwork(String s) {
    final lower = s.trim().toLowerCase();
    if (lower.isEmpty) {
      return false;
    }

    // Common network forms:
    // - Absolute URLs: http://... or https://...
    // - Protocol-relative URLs: //cdn.example.com/...
    // - Data URIs: data:image/png;base64,....
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return true;
    }
    if (lower.startsWith('//')) {
      return true; // protocol-relative
    }
    if (lower.startsWith('data:')) {
      return true; // base64 inlined images
    }

    return false;
  }

  @override
  void initState() {
    super.initState();
    _currentSource = widget.source;
  }

  Widget _buildFallback() =>
      widget.fallback ?? Container(color: AppDesignSystem.surfaceVariant);

  @override
  void didUpdateWidget(covariant AppImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source) {
      _currentSource = widget.source;
      _triedAlternate = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final source = _currentSource;
    if (source.isEmpty) {
      return _buildFallback();
    }

    if (_isNetwork(source)) {
      return Image.network(
        source,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        semanticLabel: widget.semanticLabel,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) {
            return child;
          }
          return _buildFallback();
        },
        errorBuilder: (context, error, stack) => _buildFallback(),
      );
    }

    // Local asset: attempt to load, and on error try an alternate key once.
    return Image.asset(
      source,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      semanticLabel: widget.semanticLabel,
      errorBuilder: (context, error, stack) {
        if (!_triedAlternate) {
          _triedAlternate = true;
          // If source already starts with '', try without it. Otherwise try adding it.
          final alt =
              source.startsWith('')
                  ? source.replaceFirst('', '')
                  : '$source';
          // Defer the setState to avoid modifying state during build from errorBuilder.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() {
                _currentSource = alt;
              });
            }
          });
          return _buildFallback();
        }

        return _buildFallback();
      },
    );
  }
}

/// Centralized asset keys used across the app. Add new entries here when you
/// add more images. This lets the app switch to remote URLs later by changing
/// these constants or by mapping them in one place.
class AppImages {
  AppImages._();

  // Placeholders
  static const placeholder = 'images/placeholder.png';

  // Generic images used in search screen
  static const graduation = 'images/graduation.jpg';
  static const springDress = 'images/spring-dress.jpg';
  static const twoPiece = 'images/two-piece.jpg';
  static const swimwear = 'images/swimwear.jpg';
  static const resort = 'images/resort.jpg';
  static const florals = 'images/florals.jpg';
  static const linen = 'images/linen.jpg';
  static const crochet = 'images/crochet.jpg';

  // Home screen curated images (examples)
  static const wegDesign2 =
      'images/habesha_kemis/weg_design/weg_design_2.jpg';
  static const chiffonByMessi1 =
      'images/chiffon/chiffon_by_messi/chiffon_by_messi_1.jpg';
  static const abyssiniaLeather1 =
      'images/leather/abyssinia_lether/abyssinia_lether_1.jpg';
  static const selamDesign3 =
      'images/habesha_kemis/selam_design/selam_design_3.jpg';
  static const queensCloset2 =
      'images/habesha_kemis/queens_closet/queens_closet_2.jpg';
  static const queensCloset1 =
      'images/habesha_kemis/queens_closet/queens_closet_1.jpg';
  static const wegDesign1 =
      'images/habesha_kemis/weg_design/weg_design_1.jpg';
  static const chiffonLewam1 =
      'images/chiffon/lewam_chiffon/lewam_chiffon_1.jpg';
  static const chiffonByMessi2 =
      'images/chiffon/chiffon_by_messi/chiffon_by_messi_2.jpg';

  // Add more entries here as needed.
  // Folder helpers
  static String habesha(String fileName) =>
      'images/habesha_kemis/$fileName';
  static String chiffon(String fileName) => 'images/chiffon/$fileName';
  static String leather(String fileName) => 'images/leather/$fileName';
}
