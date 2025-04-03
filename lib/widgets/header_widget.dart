import 'package:flutter/material.dart';

class HeaderWidget extends StatelessWidget {
  final Function(bool) onSearchFocus;
  final ValueChanged<String>? onCategorySelected;

  const HeaderWidget({
    required this.onSearchFocus,
    this.onCategorySelected,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSmallScreen = MediaQuery.of(context).size.width < 768;

    return Material(
      elevation: 4,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            decoration: BoxDecoration(
              color: theme.scaffoldBackgroundColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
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
                  vertical: 8,
                ),
                child: isSmallScreen
                    ? _buildMobileHeader(theme)
                    : _buildDesktopHeader(theme),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileHeader(ThemeData theme) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Zemen',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                letterSpacing: -0.5,
              ),
            ),
            Row(
              children: [
                IconButton(
                  icon: Icon(Icons.notifications, color: theme.colorScheme.onBackground),
                  onPressed: () {},
                  splashRadius: 20,
                ),
                IconButton(
                  icon: Icon(Icons.account_circle, color: theme.colorScheme.onBackground),
                  onPressed: () {},
                  splashRadius: 20,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        _buildSearchField(theme, isMobile: true),
      ],
    );
  }

  Widget _buildDesktopHeader(ThemeData theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'Zemen',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            letterSpacing: -1,
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: _buildSearchField(theme),
        ),
      ],
    );
  }

  Widget _buildSearchField(ThemeData theme, {bool isMobile = false}) {
    return TextField(
      decoration: InputDecoration(
        hintText: 'Search products...',
        prefixIcon: Icon(Icons.search, color: theme.colorScheme.onSurface.withOpacity(0.5)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        filled: true,
        fillColor: theme.colorScheme.surfaceVariant.withOpacity(0.5),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        suffixIcon: isMobile
            ? null
            : IconButton(
                icon: Icon(Icons.tune, color: theme.colorScheme.onSurface),
                onPressed: () {},
              ),
      ),
      onTap: () => onSearchFocus(true),
    );
  }
}