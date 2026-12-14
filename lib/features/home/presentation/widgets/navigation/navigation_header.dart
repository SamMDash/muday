import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../shared/providers/navigation_providers.dart';
import '../../../../../shared/models/navigation_model.dart';
import '../../../../../core/design/app_design_system.dart';
import 'package:flutter_svg/flutter_svg.dart';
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
        height: height ?? 44,
        child: Material(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(AppDesignSystem.radius3XL),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppDesignSystem.radius3XL),
            onTap: () => _openSearch(context),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppDesignSystem.radius3XL),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(color: onSurfaceColor.withValues(alpha: 0.05)),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.search, size: 18, color: onSurfaceColor),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Search products',
                            style: AppDesignSystem.bodyMedium.copyWith(
                              color: onSurfaceColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (onNotificationTap != null) ...[
                          const SizedBox(width: 4),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints.tightFor(
                              width: 32,
                              height: 32,
                            ),
                            icon: const Icon(
                              Icons.notifications_none,
                              size: 18,
                            ),
                            color: onSurfaceColor,
                            onPressed: onNotificationTap,
                          ),
                        ],
                      ],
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

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headerGround = isDark
        ? AppDesignSystem.darkBackground
        : AppDesignSystem.warmBrownDark;

    return Container(
      // FIXED: Root background container color is now fully transparent.
      // This allows the crisp background pattern from the status bar area to bleed through seamlessly.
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
            // The brand category text section below uses its natural background tint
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onSurfaceColor =
        isDark ? AppDesignSystem.darkOnSurface : AppDesignSystem.onSurface;

    final statusBarHeight = MediaQuery.of(context).padding.top;

    return SliverAppBar(
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light, // Android: white icons/text
        statusBarBrightness: Brightness.dark, // iOS: white text/icons
      ),
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      toolbarHeight: 76,
      flexibleSpace: Stack(
        fit: StackFit.expand,
        children: [
          // A quiet, solid textile ground lets the woven border remain legible.
          Positioned.fill(
            child: ColoredBox(
              color: isDark
                  ? AppDesignSystem.darkBackground
                  : AppDesignSystem.warmBrownDark,
            ),
          ),
          Positioned(
            right: 72,
            top: 2,
            width: 58,
            height: 96,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.98,
                child: SvgPicture.asset(
                  'assets/images/brand/tibeb-drape.svg',
                  fit: BoxFit.contain,
                  alignment: Alignment.topCenter,
                ),
              ),
            ),
          ),
        ],
      ),
      centerTitle: false,
      title: Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.only(left: 16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'MUDAY',
                style: TextStyle(
                  color: isDark ? AppDesignSystem.darkOnSurface : const Color(0xFFFFFCF7),
                  fontFamily: 'serif',
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 4.5,
                  height: 0.95,
                  shadows: const [
                    Shadow(
                      color: Colors.black54,
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'ROOTED IN CULTURE, WORN WITH PRIDE',
                style: TextStyle(
                  color: isDark ? AppDesignSystem.darkPrimary : const Color(0xFFE5CE9B),
                  fontFamily: 'sans-serif',
                  fontSize: 8,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.1,
                  height: 1,
                  shadows: const [
                    Shadow(
                      color: Colors.black45,
                      blurRadius: 3,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      titleSpacing: 0,
      leadingWidth: 0,
      leading: const SizedBox.shrink(),
      actionsPadding: const EdgeInsets.only(right: 8),
      actions: [
        AnimatedOpacity(
          opacity: isScrolled ? 0.0 : 1.0,
          duration: const Duration(milliseconds: 400),
          curve: isScrolled ? Curves.easeInBack : Curves.easeOut,
          child: AnimatedScale(
            scale: isScrolled ? 0.8 : 1.0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOutCubic,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  if (onShareTap != null) {
                    onShareTap!();
                  }
                },
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: onSurfaceColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.share_outlined,
                      color: isDark ? AppDesignSystem.darkOnSurface : const Color(0xFFFFFCF7),
                      size: 22,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        AnimatedOpacity(
          opacity: isScrolled ? 0.0 : 1.0,
          duration: const Duration(milliseconds: 400),
          curve: isScrolled ? Curves.easeInBack : Curves.easeOut,
          child: AnimatedScale(
            scale: isScrolled ? 0.8 : 1.0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOutCubic,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  if (onHistoryTap != null) {
                    onHistoryTap!();
                  }
                },
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: onSurfaceColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.history, color: isDark ? AppDesignSystem.darkOnSurface : const Color(0xFFFFFCF7), size: 22),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
      floating: true,
      snap: true,
      onStretchTrigger: () async {
        onScroll(false);
      },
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

  static const double _inputHeight = 44.0;
  static const double _verticalPadding = 2.0;
  static const double _extraBottomSpace =
      25.0; // Added for extra space below search bar
  static const double _totalHeight =
      _inputHeight + (_verticalPadding * 2) + _extraBottomSpace;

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
    final topPadding = MediaQuery.maybePaddingOf(context)?.top ??
        (PlatformDispatcher.instance.views.isNotEmpty
            ? PlatformDispatcher.instance.views.first.padding.top /
                PlatformDispatcher.instance.views.first.devicePixelRatio
            : 0.0);

    return SizedBox(
      height: maxExtent,
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(
            child: ColoredBox(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppDesignSystem.darkBackground
                  : AppDesignSystem.warmBrownDark,
            ),
          ),
          if (isScrolled && topPadding > 0)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: topPadding,
              child: ColoredBox(
                color: (Theme.of(context).brightness == Brightness.dark
                        ? AppDesignSystem.darkBackground
                        : AppDesignSystem.warmBrownDark)
                    .withValues(alpha: 0.96),
              ),
            ),
          Positioned(
            right: 72,
            top: 2,
            width: 58,
            height: 96,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.98,
                child: SvgPicture.asset(
                  'assets/images/brand/tibeb-drape.svg',
                  fit: BoxFit.contain,
                  alignment: Alignment.topCenter,
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(
              left: 16.0,
              right: 16.0,
              top:
                  isScrolled ? topPadding + _verticalPadding : _verticalPadding,
              bottom: _verticalPadding + _extraBottomSpace,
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
        ],
      ),
    );
  }

  @override
  double get maxExtent {
    if (!isScrolled) return _totalHeight;
    final topPadding = PlatformDispatcher.instance.views.isNotEmpty
        ? PlatformDispatcher.instance.views.first.padding.top /
            PlatformDispatcher.instance.views.first.devicePixelRatio
        : 0.0;
    return _totalHeight + topPadding;
  }

  @override
  double get minExtent => maxExtent;

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) {
    if (oldDelegate is StickySearchBarDelegate) {
      return oldDelegate.isScrolled != isScrolled;
    }
    return true;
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
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppDesignSystem.darkBackground
                  : AppDesignSystem.warmBrownDark,
            ),
          ),
          Positioned(
            right: 72,
            top: 2,
            width: 58,
            height: 96,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.98,
                child: SvgPicture.asset(
                  'assets/images/brand/tibeb-drape.svg',
                  fit: BoxFit.contain,
                  alignment: Alignment.topCenter,
                ),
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
