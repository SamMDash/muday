import 'package:zemen/core/utils/app_logger.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/foundation.dart' show kDebugMode, debugPrint, kIsWeb;
import 'package:flutter_svg/flutter_svg.dart';

class AppLogo extends StatelessWidget {
  final double? height;
  final String assetPath;
  final Color? color;
  // Common exported PNG fallback (script places PNGs here)
  // Try multiple exported PNG sizes (some platforms may prefer larger/smaller
  // variants). We attempt each in order and fall back to the SVG when all
  // PNG attempts fail.
  static const List<String> pngFallbackCandidates = [
    'assets/images/exports/zemen_nova_logo-512.png',
    'assets/images/exports/zemen_nova_logo-256.png',
    'assets/images/exports/zemen_nova_logo-128.png',
    'assets/images/exports/zemen_nova_logo-64.png',
    'assets/images/exports/zemen_nova_logo-32.png',
  ];

  const AppLogo({
    super.key,
    this.height,
    this.assetPath = 'assets/images/zemen_nova_logo.svg',
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    // Prefer the exported PNG (fast, reliable across platforms). If the PNG
    // fails to render for any reason, errorBuilder falls back to the SVG.
    // Use a sensible default height when none is provided so the logo doesn't
    // collapse to an unreadable size in places that call `AppLogo()` with no
    // explicit height (like some AppBars).
    const double defaultHeight = 28.0;
    final displayHeight = height ?? defaultHeight;

    // On web, use a simple text-based logo for reliability
    if (kIsWeb) {
      return SizedBox(
        height: displayHeight,
        child: FittedBox(
          fit: BoxFit.contain,
          child: Text(
            'MUDAY',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color ?? const Color(0xFF0b1220),
              letterSpacing: 1.2,
            ),
          ),
        ),
      );
    }

    // Recursive helper that attempts to load the PNG candidate at [index]
    // and on failure tries the next candidate. When all PNGs fail we fall
    // back to the SVG asset.
    Widget pngAt(int index) {
      final path = pngFallbackCandidates[index];
      return Image.asset(
        path,
        height: displayHeight,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          if (kDebugMode) {
            AppLogger.debug(
              'AppLogo: PNG asset failed to render ($path): $error',
            );
          }
          final next = index + 1;
          if (next < pngFallbackCandidates.length) {
            return pngAt(next);
          }
          // All PNG attempts failed — fall back to SVG.
          return SvgPicture.asset(
            assetPath,
            height: displayHeight,
            semanticsLabel: 'MUDAY',
            fit: BoxFit.contain,
            placeholderBuilder:
                (context) => SizedBox(
                  height: displayHeight,
                  child: Center(
                    child: Text('Logo', style: TextStyle(fontSize: 12)),
                  ),
                ),
            errorBuilder: (context, error, stackTrace) {
              if (kDebugMode) {
                debugPrint(
                  'AppLogo: SVG fallback failed to render ($assetPath): $error',
                );
              }
              return SizedBox(
                height: displayHeight,
                child: Center(
                  child: Text(
                    'Logo',
                    style: TextStyle(
                      fontSize: 12,
                      color: const Color(0xFF666666),
                    ),
                  ),
                ),
              );
            },
          );
        },
      );
    }

    final logo = pngAt(0);
    if (color == null) return logo;
    // Apply color tint to PNG/SVG if a color is provided. For SVG the
    // SvgPicture.asset call below will receive the color via its 'color'
    // parameter when reached through the errorBuilder chain. For PNGs we
    // apply a color filter via Image.asset's color/colorBlendMode.
    return ColorFiltered(
      colorFilter: ColorFilter.mode(color!, BlendMode.srcIn),
      child: logo,
    );
  }

  // Attempt to precache the PNG fallback; returns normally on success and throws
  // Previously used to precache PNGs; no longer needed since AppLogo now
  // directly attempts Image.asset and falls back to the SVG via errorBuilder.
}
