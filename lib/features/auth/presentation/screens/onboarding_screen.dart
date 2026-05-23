import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  final PageController _controller = PageController();
  int _page = 0;
  late AnimationController _contentController;
  late AnimationController _buttonPressController;

  // Warm palette derived from the Ethiopian illustration background
  static const Color _warmCream = Color(0xFF121212); // Almost black
  static const Color _warmGold = Color(0xFFC8956C);
  static const Color _warmBrown = Color(0xFFF5EDE6); // Light cream for contrast

  final List<_OnboardPage> pages = const [
    _OnboardPage(
      image: 'assets/images/onboarding_1.jpg',
      title: 'Modern Meets Culture',
      subtitle: 'Stylish designs that express your identity anywhere',
      buttonLabel: 'Next',
      accentColor: Color(0xFFC8956C),
    ),
    _OnboardPage(
      image: 'assets/images/onboarding_2.jpg',
      title: 'Handmade with Tradition',
      subtitle: 'Every item is crafted by skilled artisans with love',
      buttonLabel: 'Next',
      accentColor: Color(0xFF8B6E52),
    ),
    _OnboardPage(
      image: 'assets/images/onboarding_3.jpg',
      title: 'Premium Quality',
      subtitle: 'Carefully selected materials for lasting beauty',
      buttonLabel: 'Next',
      accentColor: Color(0xFFA0714F),
    ),
    _OnboardPage(
      image: 'assets/images/onboarding_4.jpg',
      title: 'Join Zemanay Members',
      subtitle:
          'Exclusive access to new collections, member-only pricing, and unique pieces',
      buttonLabel: 'Get Started',
      accentColor: Color(0xFF7A4A2E),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _contentController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _buttonPressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _contentController.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    _contentController.dispose();
    _buttonPressController.dispose();
    super.dispose();
  }

  void _next() async {
    if (_page < pages.length - 1) {
      await _buttonPressController.forward();
      _controller.nextPage(
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
      );
      _buttonPressController.reset();
    } else {
      _setSeenAndNavigate();
    }
  }

  void _back() {
    if (_page == 0) return;
    _controller.previousPage(
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _setSeenAndNavigate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('seenOnboarding', true);
    } catch (_) {}
    if (!mounted) return;
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final progress = (_page + 1) / pages.length;

    return Scaffold(
      backgroundColor: _warmCream,
      body: Stack(
        children: [
          // ── LAYER 1: Ethiopian cultural pattern — persistent full-bleed base ──
          Positioned.fill(
            child: Image.asset(
              'assets/images/ethiopian_pattern_bg.jpg',
              fit: BoxFit.cover,
              alignment: Alignment.center,
              color: Colors.black.withValues(alpha: 0.88),
              colorBlendMode: BlendMode.darken,
            ),
          ),

          // ── LAYER 2: Warm cream veil — softens the pattern, creates depth ──
          // Heavier at top/bottom, lightest in center so the pattern breathes
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    _warmCream.withValues(alpha: 0.98), // Darker at top
                    _warmCream.withValues(alpha: 0.92), // More visible in center
                    _warmCream.withValues(alpha: 0.95),
                    _warmCream.withValues(alpha: 0.99), // Darker at bottom
                  ],
                  stops: const [0.0, 0.25, 0.60, 1.0],
                ),
              ),
            ),
          ),

          // ── LAYER 3: Per-page hero image in a floating rounded card ──
          Positioned.fill(
            child: PageView.builder(
              controller: _controller,
              itemCount: pages.length,
              physics: const BouncingScrollPhysics(), // Added for smoother sliding
              onPageChanged: (i) {
                setState(() => _page = i);
                _contentController
                  ..reset()
                  ..forward();
              },
              itemBuilder: (context, index) {
                final page = pages[index];
                final pageOffset =
                    _controller.hasClients && _controller.page != null
                        ? _controller.page! - index
                        : 0.0;

                return _HeroImageCard(
                  page: page,
                  pageOffset: pageOffset,
                  fadeAnimation: _contentController,
                  screenSize: size,
                );
              },
            ),
          ),

          // ── LAYER 4: Soft gradient bridge from hero to content below ──
          Positioned(
            left: 0,
            right: 0,
            top: size.height * 0.38,
            height: size.height * 0.22,
            child: IgnorePointer(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 420),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      _warmCream.withValues(alpha: 0.94),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ── LAYER 5: Top bar — ZEMENAY logo + skip ──
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  // Brand pill — frosted glass on top of the pattern
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.38),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: _warmGold.withValues(alpha: 0.50),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          'ZEMENAY',
                          style: TextStyle(
                            color: _warmBrown,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.8,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (_page < pages.length - 1)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                        child: TextButton(
                          onPressed: _setSeenAndNavigate,
                          style: TextButton.styleFrom(
                            foregroundColor: _warmBrown,
                            backgroundColor: Colors.white.withValues(alpha: 0.38),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                              side: BorderSide(
                                color: _warmGold.withValues(alpha: 0.40),
                              ),
                            ),
                          ),
                          child: const Text(
                            'Skip',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // ── LAYER 6: Bottom content card ──
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                child: GestureDetector(
                  onHorizontalDragUpdate: (details) {
                    if (_controller.hasClients) {
                      _controller.position.moveTo(
                        _controller.position.pixels - details.delta.dx,
                      );
                    }
                  },
                  onHorizontalDragEnd: (details) {
                    if (_controller.hasClients) {
                      final double velocity = details.primaryVelocity ?? 0;
                      if (velocity < -300) {
                        _next();
                      } else if (velocity > 300) {
                        _back();
                      } else {
                        final page = _controller.page ?? 0;
                        _controller.animateToPage(
                          page.round(),
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOut,
                        );
                      }
                    }
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 380),
                        width: double.infinity,
                        height: 275,
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                        decoration: BoxDecoration(
                          // Darker frosted glass for the dark theme
                          color: const Color(0xFF1E1E1E).withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: _warmGold.withValues(alpha: 0.20),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.4),
                              blurRadius: 32,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Step indicator row
                            Row(
                              children: [
                                Text(
                                  'Step ${_page + 1} of ${pages.length}',
                                  style: TextStyle(
                                    color: _warmBrown.withValues(alpha: 0.80),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const Spacer(),
                                // Dot indicators
                                Row(
                                  children: List.generate(pages.length, (index) {
                                    final isActive = _page == index;
                                    return AnimatedContainer(
                                      duration: const Duration(milliseconds: 280),
                                      margin: const EdgeInsets.only(left: 6),
                                      height: 6,
                                      width: isActive ? 22 : 6,
                                      decoration: BoxDecoration(
                                        color:
                                            isActive
                                                ? _warmGold
                                                : _warmGold.withValues(alpha: 0.30),
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                    );
                                  }),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            // Progress bar
                            ClipRRect(
                              borderRadius: BorderRadius.circular(99),
                              child: LinearProgressIndicator(
                                minHeight: 3,
                                value: progress,
                                backgroundColor: _warmGold.withValues(alpha: 0.18),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  _warmGold,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            // Title + subtitle with animated switcher
                            Expanded(
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 320),
                                layoutBuilder: (currentChild, previousChildren) {
                                  return Stack(
                                    alignment: Alignment.topLeft,
                                    children: [
                                      ...previousChildren,
                                      if (currentChild != null) currentChild,
                                    ],
                                  );
                                },
                                switchInCurve: Curves.easeOutCubic,
                                switchOutCurve: Curves.easeInCubic,
                                transitionBuilder: (child, animation) {
                                  return FadeTransition(
                                    opacity: animation,
                                    child: SlideTransition(
                                      position: Tween<Offset>(
                                        begin: const Offset(0.04, 0),
                                        end: Offset.zero,
                                      ).animate(animation),
                                      child: child,
                                    ),
                                  );
                                },
                                child: Column(
                                  key: ValueKey<int>(_page),
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      pages[_page].title,
                                      style: TextStyle(
                                        color: _warmBrown,
                                        fontSize: 26,
                                        fontWeight: FontWeight.w800,
                                        height: 1.1,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      pages[_page].subtitle,
                                      style: TextStyle(
                                        color: _warmBrown.withValues(alpha: 0.72),
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w400,
                                        height: 1.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            // CTA buttons
                            Row(
                              children: [
                                if (_page > 0)
                                  Expanded(
                                    flex: 3,
                                    child: SizedBox(
                                      height: 52,
                                      child: OutlinedButton(
                                        onPressed: _back,
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: _warmBrown,
                                          side: BorderSide(
                                            color: _warmGold.withValues(alpha: 0.55),
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(18),
                                          ),
                                        ),
                                        child: const Text(
                                          'Back',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                if (_page > 0) const SizedBox(width: 10),
                                Expanded(
                                  flex: 5,
                                  child: AnimatedBuilder(
                                    animation: _buttonPressController,
                                    builder: (context, child) {
                                      return Transform.scale(
                                        scale:
                                            1.0 -
                                            (_buttonPressController.value * 0.04),
                                        child: child,
                                      );
                                    },
                                    child: SizedBox(
                                      height: 52,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              _warmGold,
                                              _warmBrown,
                                            ],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          ),
                                          borderRadius: BorderRadius.circular(18),
                                          boxShadow: [
                                            BoxShadow(
                                              color: _warmGold.withValues(alpha: 0.40),
                                              blurRadius: 16,
                                              offset: const Offset(0, 6),
                                            ),
                                          ],
                                        ),
                                        child: ElevatedButton(
                                          onPressed: _next,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.transparent,
                                            shadowColor: Colors.transparent,
                                            foregroundColor: Colors.white,
                                            elevation: 0,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(18),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                pages[_page].buttonLabel,
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w700,
                                                  letterSpacing: 0.2,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Icon(
                                                _page == pages.length - 1
                                                    ? Icons.check_rounded
                                                    : Icons.arrow_forward_rounded,
                                                size: 20,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// Hero image card — floats over the pattern bg
// ──────────────────────────────────────────────
class _HeroImageCard extends StatelessWidget {
  final _OnboardPage page;
  final double pageOffset;
  final Animation<double> fadeAnimation;
  final Size screenSize;

  const _HeroImageCard({
    required this.page,
    required this.pageOffset,
    required this.fadeAnimation,
    required this.screenSize,
  });

  @override
  Widget build(BuildContext context) {
    final parallaxOffset = pageOffset * screenSize.width * 0.04;

    return Padding(
      // Floating card with horizontal + top padding
      padding: const EdgeInsets.fromLTRB(20, 100, 20, 0),
      child: FadeTransition(
        opacity: CurvedAnimation(
          parent: fadeAnimation,
          curve: const Interval(0.0, 0.7, curve: Curves.easeOut),
        ),
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.05),
            end: Offset.zero,
          ).animate(CurvedAnimation(
            parent: fadeAnimation,
            curve: const Interval(0.0, 0.8, curve: Curves.easeOutCubic),
          )),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Stack(
              children: [
                // Hero photo — parallax shift
                Positioned.fill(
                  child: Transform.translate(
                    offset: Offset(parallaxOffset, 0),
                    child: Image.asset(
                      page.image,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                    ),
                  ),
                ),

                // Subtle bottom vignette so image blends into bg below
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.transparent,
                          const Color(0xFF121212).withValues(alpha: 0.60),
                          const Color(0xFF121212).withValues(alpha: 0.95),
                        ],
                        stops: const [0.0, 0.55, 0.82, 1.0],
                      ),
                    ),
                  ),
                ),

                // Subtle warm cinematic highlight orb
                Positioned(
                  top: -30,
                  right: -30 - (parallaxOffset * 0.5),
                  child: FadeTransition(
                    opacity: CurvedAnimation(
                      parent: fadeAnimation,
                      curve: const Interval(0.3, 1.0, curve: Curves.easeOut),
                    ),
                    child: Container(
                      width: 180,
                      height: 180,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFC8956C).withValues(alpha: 0.10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────
// Data model
// ──────────────────────────────────────────────
class _OnboardPage {
  final String image;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final Color accentColor;

  const _OnboardPage({
    required this.image,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.accentColor,
  });
}
