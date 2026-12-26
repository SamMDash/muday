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
                  if (onNotificationTap != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      width: 1,
                      height: 22,
                      color: onSurfaceColor.withValues(alpha: 0.14),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Notifications',
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(width: 44, height: 44),
                      icon: const Icon(Icons.notifications_none_rounded, size: 20),
                      color: onSurfaceColor,
                      onPressed: onNotificationTap,
                    ),
                  ],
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
    return screenWidth > 1024 ? 55.0 + topPadding : 85.0 + topPadding;
  }

  @override
  double get minExtent => maxExtent;

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) {
    if (oldDelegate is StickyResponsiveNavigationDelegate) {
      return oldDelegate.isScrolled != isScrolled ||
          oldDelegate.showHistoryButton != showHistoryButton;
    }
    return true;
  }
}

class CustomSliverAppBar extends StatelessWidget {
  final ValueChanged<bool> onScroll;
  final VoidCallback? onHistoryTap;
  final VoidCallback? onShareTap;
  final bool showHistoryButton;
  final bool isScrolled;

  const CustomSliverAppBar({
    super.key,
    required this.onScroll,
    this.onHistoryTap,
    this.onShareTap,
    this.showHistoryButton = false,
    this.isScrolled = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final foreground = theme.colorScheme.onSurface;
    final muted = isDark
        ? AppDesignSystem.darkOnSurfaceVariant
        : AppDesignSystem.onSurfaceVariant;

    return SliverAppBar(
      automaticallyImplyLeading: false,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      ),
      backgroundColor: theme.scaffoldBackgroundColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 72,
      titleSpacing: 0,
      centerTitle: false,
      title: Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: EdgeInsets.only(
            left: AppDesignSystem.getHomeContentInset(context),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const AppLogo(height: 27),
              const SizedBox(height: 5),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 17,
                    height: 1.5,
                    decoration: BoxDecoration(
                      color: isDark
                          ? MudayBrandTokens.champagne
                          : MudayBrandTokens.antiqueGold,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'ETHIOPIAN STYLE, REIMAGINED',
                    style: TextStyle(
                      color: muted,
                      fontSize: 7.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.0,
                      height: 1,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        if (onHistoryTap != null)
          IconButton(
            tooltip: 'Recently viewed',
            onPressed: onHistoryTap,
            icon: const Icon(Icons.history_rounded),
            style: IconButton.styleFrom(
              foregroundColor: foreground,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              fixedSize: const Size(42, 42),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        const SizedBox(width: 8),
        if (onShareTap != null)
          IconButton(
            tooltip: 'Share MUDAY',
            onPressed: onShareTap,
            icon: const Icon(Icons.ios_share_rounded),
            style: IconButton.styleFrom(
              foregroundColor: foreground,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              fixedSize: const Size(42, 42),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        SizedBox(width: AppDesignSystem.getHomeContentInset(context)),
      ],
      floating: true,
      snap: true,
      onStretchTrigger: () async => onScroll(false),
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

class StickySearchBarDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final bool isScrolled;
  final VoidCallback? onHistoryTap;

  static const double _inputHeight = 46.0;
  static const double _verticalPadding = 6.0;
  static const double _totalHeight = _inputHeight + (_verticalPadding * 2);

  StickySearchBarDelegate({
    required this.child,
    this.isScrolled = false,
    this.onHistoryTap,
  });

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final theme = Theme.of(context);
    return SizedBox(
      height: maxExtent,
      width: double.infinity,
      child: ColoredBox(
        color: theme.scaffoldBackgroundColor,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppDesignSystem.getHomeContentInset(context),
            vertical: _verticalPadding,
          ),
          child: AnimatedSearchBarWithHistory(
            isScrolled: isScrolled,
            onHistoryTap: onHistoryTap,
            child: CustomSearchBar(
              showHistoryButton: false,
              isScrolled: isScrolled,
              height: _inputHeight,
            ),
          ),
        ),
      ),
    );
  }

  @override
  double get maxExtent => _totalHeight;

  @override
  double get minExtent => _totalHeight;

  @override
  bool shouldRebuild(covariant StickySearchBarDelegate oldDelegate) =>
      oldDelegate.isScrolled != isScrolled;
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
      height: 72,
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
                    indicatorColor: AppDesignSystem.primary,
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
                  tooltip: 'Share MUDAY',
                  onPressed: onShareTap,
                  icon: const Icon(Icons.ios_share_rounded),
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
