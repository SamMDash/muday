import 'package:flutter/material.dart';
import 'package:zemen/features/home/presentation/screens/section_detail_screen.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/home/presentation/constants/section_styles.dart';
import 'package:zemen/shared/models/navigation_model.dart';

/// Helper class for navigating to section detail screens
class SectionNavigator {
  /// Navigate to a section detail screen with the given parameters
  static void navigateToSection(
    BuildContext context, {
    required String title,
    String? subtitle,
    required List<dynamic> products,
    String? backgroundImageUrl,
    Color? backgroundColor,
    CartItem Function(dynamic)? createCartItemCallback,
    List<CatalogItem>? categories,
  }) {
    // Get theme for this section
    final sectionTheme = SectionStyles.getThemeForSection(
      title,
      isDark: Theme.of(context).brightness == Brightness.dark,
    );
    Navigator.of(context).push(
      MaterialPageRoute(
        builder:
            (context) => SectionDetailScreen(
              title: title,
              subtitle: subtitle,
              products: products,
              backgroundImageUrl:
                  backgroundImageUrl ?? sectionTheme.backgroundImageUrl,
              backgroundColor: backgroundColor ?? sectionTheme.backgroundColor,
              createCartItemCallback: createCartItemCallback,
              categories: categories,
            ),
      ),
    );
  }
}
