import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../shared/providers/navigation_providers.dart';
import '../../../../../shared/models/navigation_model.dart';
import '../../../../../core/design/app_design_system.dart';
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
    final surfaceColor =
        isDark ? AppDesignSystem.darkSurface : AppDesignSystem.surface;

    return FractionallySizedBox(
      widthFactor: widthFactor,
      child: SizedBox(
        height: height ?? 46,
        child: Material(
          color: isDark ? AppDesignSystem.darkSurfaceContainer : AppDesignSystem.surfaceContainerHigh,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
            side: BorderSide(
              color: isDark ? AppDesignSystem.darkBorder : AppDesignSystem.border,
              width: 0.7,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _openSearch(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Row(
                children: [
                  Icon(Icons.search_rounded, size: 20, color: onSurfaceColor),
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
                      constraints: const BoxConstraints.tightFor(width: 34, height: 34),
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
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
    final screenWidth = MediaQuery.sizeOf(context).width;
    final artWidth = (screenWidth * 0.18).clamp(64.0, 82.0);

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
      toolbarHeight: 78,
      titleSpacing: 0,
      title: Padding(
        padding: const EdgeInsets.only(left: 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'MUDAY',
              style: TextStyle(
                color: foreground,
                fontFamily: 'Roboto',
                fontSize: 25,
                fontWeight: FontWeight.w800,
                letterSpacing: 2.8,
                height: 1,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'ETHIOPIAN ROOTS. CONTEMPORARY STYLE.',
              style: TextStyle(
                color: muted,
                fontSize: 8,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.05,
                height: 1,
              ),
            ),
          ],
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
        const SizedBox(width: 16),
      ],
      flexibleSpace: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                right: 0,
                top: -12,
                width: artWidth,
                height: 104,
                child: IgnorePointer(
                  child: ClipRect(
                    child: Align(
                      alignment: Alignment.centerRight,
                      widthFactor: 0.55,
                      child: SizedBox(
                        width: artWidth / 0.55,
                        height: 230,
                        child: Image.asset(
                          'assets/images/brand/tibeb-drape-01.png',
                          fit: BoxFit.fill,
                          filterQuality: FilterQuality.high,
                          alignment: Alignment.center,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
      floating: true,
      snap: true,
      onStretchTrigger: () async => onScroll(false),
    );
  }
}

class AnimatedSearchBarWithHistory extends StatefulWidget {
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
  State<AnimatedSearchBarWithHistory> createState() =>
      _AnimatedSearchBarWithHistoryState();
}

class _AnimatedSearchBarWithHistoryState
    extends State<AnimatedSearchBarWithHistory> {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeInOutQuart,
            margin: EdgeInsets.only(right: widget.isScrolled ? 12.0 : 0.0),
            child: widget.child,
          ),
        ),
        AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOutCubic,
          width: widget.isScrolled ? 44.0 : 0.0,
          child: AnimatedOpacity(
            opacity: widget.isScrolled ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 350),
            curve: widget.isScrolled ? Curves.elasticOut : Curves.easeInCubic,
            child:
                widget.isScrolled
                    ? _buildSlidingHistoryButton()
                    : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }

  Widget _buildSlidingHistoryButton() {
    return AnimatedScale(
      scale: widget.isScrolled ? 1.0 : 0.7,
      duration: const Duration(milliseconds: 300),
      curve: Curves.elasticOut,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onHistoryTap ?? () {},
          borderRadius: BorderRadius.circular(18),
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            child: Icon(Icons.history, size: 18, color: Colors.white),
          ),
        ),
      ),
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
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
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
  double get maxExtent => 40.0;

  @override
  double get minExtent => 40.0;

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
    return Container(
      height: 55,
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: AppDesignSystem.overlay,
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: ColoredBox(
              color: Theme.of(context).scaffoldBackgroundColor,
            ),
          ),
          Positioned(
            right: 180,
            top: 0,
            width: 42,
            height: 55,
            child: IgnorePointer(
              child: Image.asset(
                'assets/images/brand/tibeb-drape-01.png',
                fit: BoxFit.contain,
                alignment: Alignment.topCenter,
                filterQuality: FilterQuality.high,
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceXL),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDesignSystem.spaceSM,
                    vertical: AppDesignSystem.spaceXS,
                  ),
                  child: SizedBox(
                    height: 28,
                    child: AppLogo(height: 28, color: Colors.white),
                  ),
                ),
                SizedBox(width: AppDesignSystem.spaceLG),
                Expanded(
                  flex: 3,
                  child: Row(
                    children: [
                      Expanded(
                        child: TabBar(
                          controller: tabController,
                          tabs:
                              brands
                                  .map((brand) => Tab(text: brand.name))
                                  .toList(),
                          labelColor: Colors.white,
                          unselectedLabelColor: Colors.white70,
                          indicatorColor: AppDesignSystem.darkPrimary,
                          dividerColor: Colors.transparent,
                          indicatorSize: TabBarIndicatorSize.label,
                          isScrollable: true,
                          padding: const EdgeInsets.only(left: 0),
                          tabAlignment: TabAlignment.start,
                          labelStyle: AppDesignSystem.labelLarge.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                          ),
                          unselectedLabelStyle: AppDesignSystem.labelMedium
                              .copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.6,
                              ),
                          onTap: (index) {
                            if (onTabChanged != null) onTabChanged!(index);
                            ref
                                .read(selectedPrimaryCategoryProvider.notifier)
                                .selectPrimaryCategory(brands[index].name);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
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
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Wrap(
                    spacing: 2,
                    children: [
                      _buildCoolIconButton(
                        context,
                        Icons.share_outlined,
                        onTap: onShareTap ?? () {},
                      ),
                      _buildCoolIconButton(context, Icons.person_outline),
                      _buildCoolIconButton(context, Icons.favorite_border),
                      _buildCoolIconButton(
                        context,
                        Icons.shopping_bag_outlined,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoolIconButton(
    BuildContext context,
    IconData icon, {
    VoidCallback? onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor =
        isDark ? AppDesignSystem.darkSurface : AppDesignSystem.surface;
    final borderCol =
        isDark ? AppDesignSystem.darkBorder : AppDesignSystem.border;
    final iconColor =
        isDark ? AppDesignSystem.darkOnSurface : AppDesignSystem.onSurface;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceXS),
      child: Material(
        color: surfaceColor,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
          onTap: onTap,
          hoverColor:
              isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : Colors.black.withValues(alpha: 0.05),
          focusColor:
              isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : Colors.black.withValues(alpha: 0.05),
          splashColor: AppDesignSystem.primary.withValues(alpha: 0.08),
          child: Container(
            padding: EdgeInsets.all(AppDesignSystem.spaceSM),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
              border: Border.all(color: borderCol, width: 0.5),
            ),
            child: Icon(
              icon,
              size: AppDesignSystem.iconSizeSM,
              color: iconColor,
            ),
          ),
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
    return TabBar(
      controller: _tabController,
      tabs: brands.map((brand) => Tab(text: brand.name)).toList(),
      labelColor:
          Theme.of(context).brightness == Brightness.dark
              ? AppDesignSystem.darkOnSurface
              : AppDesignSystem.onSurface,
      unselectedLabelColor:
          Theme.of(context).brightness == Brightness.dark
              ? AppDesignSystem.darkOnSurfaceVariant
              : AppDesignSystem.onSurfaceVariant,
      indicatorColor: AppDesignSystem.darkPrimary,
      dividerColor: Colors.transparent,
      indicatorSize: TabBarIndicatorSize.label,
      isScrollable: true,
      tabAlignment: TabAlignment.start,
      labelStyle: AppDesignSystem.labelLarge.copyWith(
        fontWeight: FontWeight.bold,
      ),
      unselectedLabelStyle: AppDesignSystem.labelMedium,
    );
  }
}
