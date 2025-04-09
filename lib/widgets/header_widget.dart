import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/providers/theme_provider.dart';

class HeaderWidget extends ConsumerWidget {
  final Function(bool) onSearchFocus;
  final ValueChanged<String>? onCategorySelected;
  final TextEditingController searchController;

  HeaderWidget({
    required this.onSearchFocus,
    this.onCategorySelected,
    TextEditingController? searchController,
    super.key,
  }) : searchController = searchController ?? TextEditingController();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDarkMode = ref.watch(themeProvider);
    final isSmallScreen = MediaQuery.of(context).size.width < 768;

    return Material(
      color: Colors.transparent,
      elevation: 0,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            decoration: BoxDecoration(
              color: theme.scaffoldBackgroundColor,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha((0.05 * 255).toInt()),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: SafeArea(
              bottom: false,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: EdgeInsets.symmetric(
                  horizontal: isSmallScreen ? 16 : 24,
                  vertical: 12,
                ),
                child: isSmallScreen
                    ? _buildMobileHeader(theme, isDarkMode, context)
                    : _buildDesktopHeader(theme, isDarkMode, context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileHeader(ThemeData theme, bool isDarkMode, BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.shopping_bag,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Zemen',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                _buildIconButton(
                  icon: Icons.search,
                  theme: theme,
                  onPressed: () {
                    // Navigate to search screen
                    context.push('/search');
                  },
                ),
                _buildIconButton(
                  icon: Icons.dark_mode,
                  theme: theme,
                  onPressed: () {
                    // Theme toggle will be handled by Riverpod
                  },
                ),
                _buildIconButton(
                  icon: Icons.notifications_outlined,
                  theme: theme,
                  onPressed: () {},
                ),
                _buildIconButton(
                  icon: Icons.person_outline,
                  theme: theme,
                  onPressed: () {},
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDesktopHeader(ThemeData theme, bool isDarkMode, BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.shopping_bag,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Zemen',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: _buildSearchField(theme, isDarkMode, context: context),
          ),
        ),
        Row(
          children: [
            _buildIconButton(
              icon: Icons.dark_mode,
              theme: theme,
              onPressed: () {
                // Theme toggle will be handled by Riverpod
              },
            ),
            _buildIconButton(
              icon: Icons.notifications_outlined,
              theme: theme,
              onPressed: () {},
            ),
            _buildIconButton(
              icon: Icons.person_outline,
              theme: theme,
              onPressed: () {},
              showIndicator: true,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSearchField(ThemeData theme, bool isDarkMode, {bool isMobile = false, required BuildContext context}) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha((0.05 * 255).toInt()),
            blurRadius: 10,
            spreadRadius: 0,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: searchController,
        decoration: InputDecoration(
          hintText: 'Search products...',
          hintStyle: TextStyle(
            color: isDarkMode
                ? Colors.grey.shade400
                : Colors.grey.shade600,
            fontSize: 14,
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: theme.colorScheme.onSurface.withAlpha((0.6 * 255).toInt()),
            size: 20,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: isDarkMode
              ? Colors.grey.shade800
              : theme.colorScheme.surfaceContainerHighest.withAlpha((0.5 * 255).toInt()),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
          suffixIcon: isMobile
              ? null
              : IconButton(
                  icon: Icon(
                    Icons.tune_rounded,
                    color: theme.colorScheme.onSurface.withAlpha((0.7 * 255).toInt()),
                    size: 20,
                  ),
                  onPressed: () {
                    // Navigate to search screen with filters
                    context.push('/search');
                  },
                ),
        ),
        style: TextStyle(
          fontSize: 14,
        ),
        onTap: () => onSearchFocus(true),
        onSubmitted: (value) {
          if (value.isNotEmpty) {
            // Navigate to search screen with query
            context.push('/search?q=$value');
          } else {
            // Navigate to search screen without query
            context.push('/search');
          }
        },
      ),
    );
  }

  Widget _buildIconButton({
    required IconData icon,
    required ThemeData theme,
    required VoidCallback onPressed,
    bool showIndicator = false,
  }) {
    return Stack(
      children: [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withAlpha((0.5 * 255).toInt()),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: Icon(icon, size: 22),
            color: theme.colorScheme.onSurface,
            splashRadius: 24,
            onPressed: onPressed,
          ),
        ),
        if (showIndicator)
          Positioned(
            top: 6,
            right: 6,
            child: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                shape: BoxShape.circle,
                border: Border.all(
                  color: theme.scaffoldBackgroundColor,
                  width: 1.5,
                ),
              ),
            ),
          ),
      ],
    );
  }
}