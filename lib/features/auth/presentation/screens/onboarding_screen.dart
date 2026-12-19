import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';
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

  final List<_OnboardPage> pages = const [
    _OnboardPage(
      image: 'assets/images/onboarding_1.jpg',
      title: 'A New Perspective on Ethiopian Style',
      subtitle: 'Discover contemporary pieces shaped by the colours, forms and character of Ethiopia',
      buttonLabel: 'Next',
    ),
    _OnboardPage(
      image: 'assets/images/onboarding_2.jpg',
      title: 'Explore Distinctive Finds',
      subtitle: 'Browse pieces from independent sellers and discover details that make each listing distinct',
      buttonLabel: 'Next',
    ),
    _OnboardPage(
      image: 'assets/images/onboarding_3.jpg',
      title: 'Find Your Own Expression',
      subtitle: 'Explore styles, compare product details and choose what feels right for you',
      buttonLabel: 'Next',
    ),
    _OnboardPage(
      image: 'assets/images/onboarding_4.jpg',
      title: 'Welcome to MUDAY',
      subtitle: 'A marketplace for discovering Ethiopian style, products and sellers in one place',
      buttonLabel: 'Get Started',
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
    final progress = (_page + 1) / pages.length;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Full-bleed onboarding pages
          PageView.builder(
            controller: _controller,
            itemCount: pages.length,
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

              return _OnboardingPage(
                page: page,
                pageOffset: pageOffset,
                fadeAnimation: _contentController,
              );
            },
          ),

          // Top controls
          SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(AppDesignSystem.getResponsivePadding(context).left, 12, AppDesignSystem.getResponsivePadding(context).left, 0),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.28),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.24),
                        width: 1,
                      ),
                    ),
                    child: const Text(
                      'MUDAY',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.6,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (_page < pages.length - 1)
                    TextButton(
                      onPressed: _setSeenAndNavigate,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: Colors.black.withValues(alpha: 0.28),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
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
                ],
              ),
            ),
          ),

          // Progress and bottom content card
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.fromLTRB(AppDesignSystem.getResponsivePadding(context).left, 0, AppDesignSystem.getResponsivePadding(context).left, 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 580),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                    decoration: BoxDecoration(
                      color: const Color(0xD91C1713),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: const Color(0x66D8B982),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.28),
                          blurRadius: 28,
                          offset: const Offset(0, 14),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                      Row(
                        children: [
                          Text(
                            'Step ${_page + 1} of ${pages.length}',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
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
                                          ? Colors.white
                                          : Colors.white.withValues(
                                            alpha: 0.35,
                                          ),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          minHeight: 4,
                          value: progress,
                          backgroundColor: Colors.white.withValues(alpha: 0.18),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 320),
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
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                height: 1.1,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              pages[_page].subtitle,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.88),
                                fontSize: 15,
                                fontWeight: FontWeight.w400,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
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
                                    foregroundColor: Colors.white,
                                    side: BorderSide(
                                      color: Colors.white.withValues(
                                        alpha: 0.38,
                                      ),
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
                                      (_buttonPressController.value * 0.05),
                                  child: child,
                                );
                              },
                              child: SizedBox(
                                height: 52,
                                child: ElevatedButton(
                                  onPressed: _next,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFF4EBDD),
                                    foregroundColor: const Color(0xFF30241D),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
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
                        ],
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
    );
  }
}

// Individual onboarding page with parallax and animations
class _OnboardingPage extends StatelessWidget {
  final _OnboardPage page;
  final double pageOffset;
  final Animation<double> fadeAnimation;

  const _OnboardingPage({
    required this.page,
    required this.pageOffset,
    required this.fadeAnimation,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final parallaxOffset = pageOffset * size.width * 0.05;

    return Stack(
      children: [
        // Show the full image on every screen size (no crop).
        Positioned.fill(
          child: ColoredBox(
            color: Colors.black,
            child: Transform.translate(
              offset: Offset(parallaxOffset, 0),
              child: Image.asset(
                page.image,
                fit: BoxFit.contain,
                alignment: Alignment.center,
              ),
            ),
          ),
        ),

        // Contrast layers for text readability and premium depth
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.black.withValues(alpha: 0.68),
                  Colors.black.withValues(alpha: 0.25),
                  Colors.black.withValues(alpha: 0.82),
                ],
                stops: const [0.0, 0.45, 1.0],
              ),
            ),
          ),
        ),

        // Soft highlight to make each image feel more cinematic
        Positioned(
          top: -40,
          left: -80 + (pageOffset * 20),
          child: FadeTransition(
            opacity: CurvedAnimation(
              parent: fadeAnimation,
              curve: const Interval(0.2, 1.0, curve: Curves.easeOut),
            ),
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _OnboardPage {
  final String image;
  final String title;
  final String subtitle;
  final String buttonLabel;

  const _OnboardPage({
    required this.image,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
  });
}