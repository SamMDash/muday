import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../shared/providers/navigation_providers.dart';
import '../../../../../shared/models/navigation_model.dart';
import '../../../../../core/design/app_design_system.dart';
import '../../../../../core/design/muday_brand_tokens.dart';
import '../../../../../shared/widgets/app_logo.dart';

/// A minimalist search bar component with modern black and white design
class CustomSearchBar extends StatelessWidget {
  final VoidCallback? onNotificationTap;
  final bool showHistoryButton;
  final bool isScrolled;
  final double widthFactor;
  final double? height;

  const CustomSearchBar({
    super.key,
    this.onNotificationTap,
    this.showHistoryButton = false,
    this.isScrolled = false,
    this.widthFactor = 1.0,
    this.height,
  });

  void _openSearch(BuildContext context) {
    context.push('/search');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onSurfaceColor =
        isDark ? AppDesignSystem.darkOnSurface : AppDesignSystem.onSurface;

    return FractionallySizedBox(
      widthFactor: widthFactor,
      child: SizedBox(
        height: height ?? 46,
        child: Material(
          color: isDark ? MudayBrandTokens.darkSurface : MudayBrandTokens.porcelain,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: isDark
                  ? MudayBrandTokens.darkRaised.withValues(alpha: 0.8)
                  : MudayBrandTokens.stone.withValues(alpha: 0.72),
              width: 0.8,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _openSearch(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
              child: Row(
                children: [
                  Icon(
                    Icons.search_rounded,
                    size: 21,
                    color: isDark ? MudayBrandTokens.champagne : MudayBrandTokens.antiqueGold,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Search products, brands and more',
                      style: AppDesignSystem.bodyMedium.copyWith(
                        color: onSurfaceColor.withValues(alpha: 0.72),
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ResponsiveNavigationHeader extends ConsumerWidget {
  final TabController tabController;
  final Function(int)? onTabChanged;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onHistoryTap;
  final VoidCallback? onShareTap;
  final bool showHistoryButton;
  final bool isScrolled;

  const ResponsiveNavigationHeader({
    super.key,
    required this.tabController,
    this.onTabChanged,
    this.onNotificationTap,
    this.onHistoryTap,
    this.onShareTap,
    this.showHistoryButton = false,
    this.isScrolled = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth > 1024) {
      return LargeScreenNavigationHeader(
        tabController: tabController,
        onTabChanged: onTabChanged,
        onNotificationTap: onNotificationTap,
        onHistoryTap: onHistoryTap,
        onShareTap: onShareTap,
        showHistoryButton: showHistoryButton,
        isScrolled: isScrolled,
      );
    }

    // The header and catalogue canvas share one surface in both themes.
    final headerGround = Theme.of(context).scaffoldBackgroundColor;

    return Container(
      color: headerGround,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            SizedBox(
              height: 42,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppDesignSystem.getHomeContentInset(context),
                  vertical: 2.0,
                ),
                child: AnimatedSearchBarWithHistory(
                  isScrolled: isScrolled,
                  onHistoryTap: onHistoryTap,
                  child: CustomSearchBar(
                    onNotificationTap: onNotificationTap,
                    showHistoryButton: showHistoryButton,
                    isScrolled: isScrolled,
                  ),
                ),
              ),
            ),
            // Keep the category row on the same uninterrupted header ground.
            Container(
              height: 40,
              color: headerGround,
              child: NavigationSection(
                tabController: tabController,
                onTabChanged: onTabChanged,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StickyResponsiveNavigationDelegate
    extends SliverPersistentHeaderDelegate {
  final TabController tabController;
  final Function(int)? onTabChanged;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onHistoryTap;
  final VoidCallback? onShareTap;
  final bool showHistoryButton;
  final bool isScrolled;

  StickyResponsiveNavigationDelegate({
    required this.tabController,
    this.onTabChanged,
    this.onNotificationTap,
    this.onHistoryTap,
    this.onShareTap,
    this.showHistoryButton = false,
    this.isScrolled = false,
  });

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final bool currentlyScrolled = isScrolled || shrinkOffset > 0;
    return Container(
      color: Colors.transparent,
      child: ResponsiveNavigationHeader(
        tabController: tabController,
        onTabChanged: onTabChanged,
        onNotificationTap: onNotificationTap,
        onHistoryTap: onHistoryTap,
        onShareTap: onShareTap,
        showHistoryButton: showHistoryButton,
        isScrolled: currentlyScrolled,
      ),
    );
  }

  @override
  double get maxExtent {
    final view = PlatformDispatcher.instance.views.first;
    final screenWidth = view.physicalSize.width / view.devicePixelRatio;
    final topPadding = view.padding.top / view.devicePixelRatio;
    return screenWidth > 1024 ? 72.0 + topPadding : 85.0 + topPadding;
  }

  @override
  double get minExtent {
    final view = PlatformDispatcher.instance.views.first;
    final topPadding = view.padding.top / view.devicePixelRatio;
    final screenWidth = view.physicalSize.width / view.devicePixelRatio;
    return screenWidth > 1024 ? 64.0 + topPadding : maxExtent;
  }

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) {
    if (oldDelegate is StickyResponsiveNavigationDelegate) {
      return oldDelegate.isScrolled != isScrolled ||
          oldDelegate.showHistoryButton != showHistoryButton;
    }
    return true;
  }
}

/// A single coordinated mobile header that transitions from an editorial
/// expanded layout into a compact pinned toolbar while the category row stays
/// independently pinned below it.
class CustomSliverAppBar extends SliverPersistentHeaderDelegate {
  final VoidCallback? onNotificationTap;
  final bool isScrolled;

  CustomSliverAppBar({
    this.onNotificationTap,
    this.isScrolled = false,
  });

  static const double _expandedContentHeight = 116;
  static const double _collapsedContentHeight = 64;

  @override
  double get maxExtent =>
      _expandedContentHeight + WidgetsBinding.instance.platformDispatcher.views.first.padding.top /
          WidgetsBinding.instance.platformDispatcher.views.first.devicePixelRatio;

  @override
  double get minExtent =>
      _collapsedContentHeight + WidgetsBinding.instance.platformDispatcher.views.first.padding.top /
          WidgetsBinding.instance.platformDispatcher.views.first.devicePixelRatio;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final topInset = MediaQuery.paddingOf(context).top;
    final collapseRange = maxExtent - minExtent;
    final progress = collapseRange <= 0
        ? 1.0
        : (shrinkOffset / collapseRange).clamp(0.0, 1.0);
    final accent = isDark
        ? MudayBrandTokens.champagne
        : MudayBrandTokens.antiqueGold;
    final border = theme.dividerColor.withValues(alpha: 0.45);

    return Material(
      color: theme.scaffoldBackgroundColor,
      child: Column(
        children: [
          SizedBox(height: topInset),
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Expanded state: brand identity, search and supporting label.
                Opacity(
                  opacity: 1 - progress,
                  child: IgnorePointer(
                    ignoring: progress > 0.15,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        AppDesignSystem.getHomeContentInset(context),
                        8,
                        AppDesignSystem.getHomeContentInset(context),
                        8,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                const Expanded(
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: AppLogo(height: 27),
                                  ),
                                ),
                                if (onNotificationTap != null)
                                  _HeaderCircleAction(
                                    tooltip: 'Notifications',
                                    icon: Icons.notifications_none_rounded,
                                    color: theme.colorScheme.onSurface,
                                    onPressed: onNotificationTap!,
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 44,
                            child: CustomSearchBar(height: 44),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // Collapsed state: logo, circular search and notifications.
                Opacity(
                  opacity: progress,
                  child: IgnorePointer(
                    ignoring: progress < 0.85,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: AppDesignSystem.getHomeContentInset(context),
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: AppLogo(height: 24),
                            ),
                          ),
                          _HeaderCircleAction(
                            tooltip: 'Search',
                            icon: Icons.search_rounded,
                            color: accent,
                            onPressed: () => context.push('/search'),
                          ),
                          const SizedBox(width: 8),
                          if (onNotificationTap != null)
                            _HeaderCircleAction(
                              tooltip: 'Notifications',
                              icon: Icons.notifications_none_rounded,
                              color: theme.colorScheme.onSurface,
                              onPressed: onNotificationTap!,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(height: 0.7, color: border),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant CustomSliverAppBar oldDelegate) =>
      oldDelegate.onNotificationTap != onNotificationTap ||
      oldDelegate.isScrolled != isScrolled;
}

class _HeaderCircleAction extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  const _HeaderCircleAction({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Material(
      color: isDark ? MudayBrandTokens.darkSurface : MudayBrandTokens.porcelain,
      shape: CircleBorder(
        side: BorderSide(
          color: isDark ? MudayBrandTokens.darkRaised : MudayBrandTokens.stone,
          width: 0.8,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 42,
          height: 42,
          child: Tooltip(
            message: tooltip,
            child: Icon(icon, size: 20, color: color),
          ),
        ),
      ),
    );
  }
}

/// Expands into a full search field at the top of the page and morphs into
/// a compact circular search action once the catalogue is being scrolled.
class AnimatedSearchBarWithHistory extends StatelessWidget {
  final Widget child;
  final bool isScrolled;
  final VoidCallback? onHistoryTap;

  const AnimatedSearchBarWithHistory({
    super.key,
    required this.child,
    this.isScrolled = false,
    this.onHistoryTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark
        ? MudayBrandTokens.champagne
        : MudayBrandTokens.antiqueGold;

    return LayoutBuilder(
      builder: (context, constraints) {
        return Align(
          alignment: Alignment.centerRight,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeInOutCubic,
            width: isScrolled ? 44 : constraints.maxWidth,
            height: 44,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              reverseDuration: const Duration(milliseconds: 160),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.88, end: 1).animate(animation),
                  child: child,
                ),
              ),
              child: isScrolled
                  ? Material(
                      key: const ValueKey('collapsed-search-action'),
                      color: isDark
                          ? MudayBrandTokens.darkSurface
                          : MudayBrandTokens.porcelain,
                      shape: CircleBorder(
                        side: BorderSide(
                          color: isDark
                              ? MudayBrandTokens.darkRaised
                              : MudayBrandTokens.stone,
                          width: 0.8,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => GoRouter.of(context).push('/search'),
                        customBorder: const CircleBorder(),
                        child: Center(
                          child: Icon(
                            Icons.search_rounded,
                            size: 21,
                            color: accent,
                          ),
                        ),
                      ),
                    )
                  : SizedBox(
                      key: const ValueKey('expanded-search-field'),
                      width: constraints.maxWidth,
                      child: child,
                    ),
            ),
          ),
        );
      },
    );
  }
}

class StickyNavigationDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;

  StickyNavigationDelegate({required this.child});

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return child;
  }

  @override
  double get maxExtent => 42.0;

  @override
  double get minExtent => 42.0;

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) =>
      true;
}

class LargeScreenNavigationHeader extends ConsumerWidget {
  final TabController tabController;
  final Function(int)? onTabChanged;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onHistoryTap;
  final VoidCallback? onShareTap;
  final bool showHistoryButton;
  final bool isScrolled;

  const LargeScreenNavigationHeader({
    super.key,
    required this.tabController,
    this.onTabChanged,
    this.onNotificationTap,
    this.onHistoryTap,
    this.onShareTap,
    this.showHistoryButton = false,
    this.isScrolled = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brandsAsync = ref.watch(primaryCategoryProvider);

    return brandsAsync.when(
      data: (brands) => _buildHeader(context, ref, brands),
      loading:
          () => Container(
            height: 55,
            color: AppDesignSystem.surface,
            child: const Center(child: CircularProgressIndicator()),
          ),
      error:
          (error, _) => Container(
            height: 55,
            color: AppDesignSystem.surface,
            child: Center(child: Text('Error: $error')),
          ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    WidgetRef ref,
    List<CatalogItem> brands,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final foreground = theme.colorScheme.onSurface;

    return Container(
      height: isScrolled ? 64 : 72,
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(
          bottom: BorderSide(
            color: theme.dividerColor.withValues(alpha: 0.45),
            width: 0.7,
          ),
        ),
      ),
      child: Padding(
            padding: const EdgeInsets.only(left: 28, right: 96),
            child: Row(
              children: [
                const SizedBox(
                  width: 142,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: AppLogo(height: 25),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 5,
                  child: TabBar(
                    controller: tabController,
                    tabs: brands.map((brand) => Tab(text: brand.name)).toList(),
                    labelColor: foreground,
                    unselectedLabelColor: isDark
                        ? AppDesignSystem.darkOnSurfaceVariant
                        : AppDesignSystem.onSurfaceVariant,
                    indicator: BoxDecoration(
                      color: isDark
                          ? MudayBrandTokens.champagne.withValues(alpha: 0.13)
                          : MudayBrandTokens.antiqueGold.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(10),
                      border: Border(
                        bottom: BorderSide(
                          color: isDark
                              ? MudayBrandTokens.champagne
                              : MudayBrandTokens.antiqueGold,
                          width: 1.6,
                        ),
                      ),
                    ),
                    dividerColor: Colors.transparent,
                    indicatorSize: TabBarIndicatorSize.label,
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    labelStyle: AppDesignSystem.labelMedium.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    unselectedLabelStyle: AppDesignSystem.labelMedium,
                    onTap: (index) {
                      onTabChanged?.call(index);
                      ref
                          .read(selectedPrimaryCategoryProvider.notifier)
                          .selectPrimaryCategory(brands[index].name);
                    },
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  flex: 3,
                  child: AnimatedSearchBarWithHistory(
                    isScrolled: isScrolled,
                    child: CustomSearchBar(
                      onNotificationTap: onNotificationTap,
                      height: 44,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                IconButton(
                  tooltip: 'Notifications',
                  onPressed: onNotificationTap,
                  icon: const Icon(Icons.notifications_none_rounded),
                  style: IconButton.styleFrom(
                    foregroundColor: foreground,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    fixedSize: const Size(44, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ],
            ),
          ),
    );
  }


}

class NavigationSection extends ConsumerStatefulWidget {
  final Function(int)? onTabChanged;
  final TabController? tabController;

  const NavigationSection({super.key, this.onTabChanged, this.tabController});

  @override
  ConsumerState<NavigationSection> createState() => _NavigationSectionState();
}

class _NavigationSectionState extends ConsumerState<NavigationSection>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedTabIndex = 0;
  bool _ownsTabController = false;
  List<CatalogItem> _brands = [];

  @override
  void initState() {
    super.initState();
    _initializeTabController();
  }

  void _initializeTabController() {
    if (widget.tabController != null) {
      _tabController = widget.tabController!;
      _ownsTabController = false;
    } else {
      _tabController = TabController(length: 1, vsync: this, initialIndex: 0);
      _ownsTabController = true;
    }
    _addTabListener();
  }

  void _addTabListener() {
    _tabController.addListener(_onTabChange);
  }

  void _onTabChange() {
    if (!_tabController.indexIsChanging &&
        _tabController.index != _selectedTabIndex) {
      setState(() {
        _selectedTabIndex = _tabController.index;
      });
      if (_brands.isNotEmpty && _tabController.index < _brands.length) {
        ref
            .read(selectedPrimaryCategoryProvider.notifier)
            .selectPrimaryCategory(_brands[_tabController.index].name);
      }
      if (widget.onTabChanged != null) {
        widget.onTabChanged!(_tabController.index);
      }
    }
  }

  @override
  void didUpdateWidget(NavigationSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tabController != oldWidget.tabController) {
      if (_ownsTabController) {
        _tabController.removeListener(_onTabChange);
        _tabController.dispose();
      } else {
        oldWidget.tabController?.removeListener(_onTabChange);
      }
      _initializeTabController();
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChange);
    if (_ownsTabController) {
      _tabController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brandsAsync = ref.watch(primaryCategoryProvider);

    return brandsAsync.when(
      data: (brands) {
        _brands = brands;
        _updateTabControllerIfNeeded(brands);
        _syncWithSelectedPrimaryCategory(brands);
        return _buildTabBar(brands);
      },
      loading:
          () => const SizedBox(
            height: 50,
            child: Center(child: CircularProgressIndicator()),
          ),
      error:
          (error, _) => SizedBox(
            height: 50,
            child: Center(child: Text('Error loading brands: $error')),
          ),
    );
  }

  void _updateTabControllerIfNeeded(List<CatalogItem> brands) {
    if (_ownsTabController && _tabController.length != brands.length) {
      _tabController.removeListener(_onTabChange);
      _tabController.dispose();
      _tabController = TabController(
        length: brands.length,
        vsync: this,
        initialIndex: _selectedTabIndex < brands.length ? _selectedTabIndex : 0,
      );
      _addTabListener();
    }
  }

  void _syncWithSelectedPrimaryCategory(List<CatalogItem> brands) {
    final selectedPrimaryCategory = ref.watch(selectedPrimaryCategoryProvider);
    final selectedBrandIndex = brands.indexWhere(
      (brand) =>
          brand.name.toLowerCase() == selectedPrimaryCategory.toLowerCase(),
    );
    if (selectedBrandIndex != -1 &&
        _tabController.index != selectedBrandIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _tabController.index != selectedBrandIndex) {
          _tabController.index = selectedBrandIndex;
          _selectedTabIndex = selectedBrandIndex;
        }
      });
    }
  }

  Widget _buildTabBar(List<CatalogItem> brands) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: 42,
      child: TabBar(
        controller: _tabController,
        tabs: brands.map((brand) => Tab(text: brand.name)).toList(),
        labelColor: isDark
            ? MudayBrandTokens.champagne
            : MudayBrandTokens.ink,
        unselectedLabelColor: isDark
            ? AppDesignSystem.darkOnSurfaceVariant
            : AppDesignSystem.onSurfaceVariant,
        indicator: BoxDecoration(
          color: isDark
              ? MudayBrandTokens.champagne.withValues(alpha: 0.13)
              : MudayBrandTokens.antiqueGold.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(10),
          border: Border(
            bottom: BorderSide(
              color: isDark
                  ? MudayBrandTokens.champagne
                  : MudayBrandTokens.antiqueGold,
              width: 1.6,
            ),
          ),
        ),
        indicatorPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: -5),
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.label,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        labelPadding: const EdgeInsets.symmetric(horizontal: 14),
        labelStyle: AppDesignSystem.labelMedium.copyWith(
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: AppDesignSystem.labelMedium,
      ),
    );
  }
}
