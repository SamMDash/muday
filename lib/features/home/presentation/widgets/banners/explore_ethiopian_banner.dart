import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/design/muday_glass_surface.dart';
import 'package:zemen/core/design/muday_brand_tokens.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/shared/widgets/auth_action_buttons.dart';

/// ExploreEthiopianBanner is a hero promotional banner showcasing authentic Ethiopian products.
/// Features image on the right, text on the left, and decorative Ethiopian pattern border.
class ExploreEthiopianBanner extends ConsumerWidget {
  final VoidCallback? onButtonPressed;

  const ExploreEthiopianBanner({super.key, this.onButtonPressed});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authServiceProvider);
    final isSubscribed =
        authState.user != null && !authState.pendingRegistrationFee;

    // Don't show banner if user is already subscribed
    if (isSubscribed) {
      return const SizedBox.shrink();
    }

    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = AppDesignSystem.isMobile(context);

    return MudayGlassSurface(
      margin: EdgeInsets.all(AppDesignSystem.spaceMD),
      borderRadius: AppDesignSystem.radiusLG,
      blur: 0,
      tintColor: Theme.of(context).brightness == Brightness.dark
          ? MudayBrandTokens.champagne
          : MudayBrandTokens.antiqueGold,
      borderColor: Theme.of(context).brightness == Brightness.dark
          ? MudayBrandTokens.champagne
          : MudayBrandTokens.bronze,
      tintOpacity: Theme.of(context).brightness == Brightness.dark ? 0.13 : 0.12,
      borderOpacity: 0.20,
      shadow: false,
      child: Column(
        children: [
          // Main content area with image and text
          Padding(
            padding: EdgeInsets.all(AppDesignSystem.spaceMD),
            child:
                isMobile
                    ? _buildMobileLayout(context)
                    : _buildDesktopLayout(context),
          ),

          // Decorative Ethiopian pattern border
          _buildDecorativeBorder(),
        ],
      ),
    );
  }

  /// Mobile layout: stacked vertically, text first, then image
  Widget _buildMobileLayout(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _buildTextContent(),
        const SizedBox(height: AppDesignSystem.spaceMD),
        _buildImage(context, 120),
        const SizedBox(height: AppDesignSystem.spaceMD),
        _buildButton(context),
      ],
    );
  }

  /// Desktop layout: side by side with text on left, image on right
  Widget _buildDesktopLayout(BuildContext context) {
    return Row(
      children: [
        // Left side: text
        Expanded(
          flex: 1,
          child: Padding(
            padding: const EdgeInsets.only(right: AppDesignSystem.spaceMD),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildTextContent(),
                const SizedBox(height: AppDesignSystem.spaceMD),
                _buildButton(context),
              ],
            ),
          ),
        ),

        // Right side: image
        Expanded(flex: 1, child: _buildImage(context, 180)),
      ],
    );
  }

  /// Text content: title and subtitle
  Widget _buildTextContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Explore Authentic\nEthiopian Products',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppDesignSystem.primary,
            height: 1.3,
          ),
        ),
        const SizedBox(height: AppDesignSystem.spaceSM),
        Text(
          'Discover the culture of Ethiopia, buy authentic goods',
          style: TextStyle(
            fontSize: 14,
            color: AppDesignSystem.onSurfaceVariant,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  /// Membership button
  Widget _buildButton(BuildContext context) {
    return AuthActionButtons(onComplete: onButtonPressed);
  }

  /// Circular image with border
  Widget _buildImage(BuildContext context, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppDesignSystem.warmGold, width: 3),
        boxShadow: [
          BoxShadow(
            color: AppDesignSystem.warmGold.withValues(alpha: 0.25),
            blurRadius: 12,
            spreadRadius: 2,
          ),
        ],
      ),
      child: ClipOval(
        child: Image.network(
          'https://images.unsplash.com/photo-1531746020798-e6953c6e8e04?w=400&h=400&fit=crop',
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              color: AppDesignSystem.warmGoldLight,
              child: Icon(
                Icons.person,
                size: size * 0.5,
                color: AppDesignSystem.primary,
              ),
            );
          },
        ),
      ),
    );
  }

  /// Decorative Ethiopian geometric pattern border
  Widget _buildDecorativeBorder() {
    return Column(
      children: [
        // Top gold line
        Container(height: 2, color: AppDesignSystem.warmGold),

        // Striped pattern area
        Container(
          height: 16,
          color: AppDesignSystem.warmGoldLight.withValues(alpha: 0.3),
          child: Row(
            children: List.generate(
              20,
              (index) => Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color:
                        index % 2 == 0
                            ? AppDesignSystem.warmGold
                            : AppDesignSystem.warmOcher,
                    border: Border.symmetric(
                      vertical: BorderSide(color: Colors.white, width: 0.5),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        // Bottom gold line
        Container(height: 2, color: AppDesignSystem.warmGold),
      ],
    );
  }
}
