import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;

  final List<_OnboardPage> pages = const [
    _OnboardPage(
      image: 'assets/images/onboarding_1.jpg',
      title: 'Modern Meets Culture',
      subtitle: 'Stylish designs that express your identity anywhere',
      buttonLabel: 'Next',
    ),
    _OnboardPage(
      image: 'assets/images/onboarding_2.jpg',
      title: 'Handmade with Tradition',
      subtitle: 'Every item is crafted by skilled artisans with love',
      buttonLabel: 'Next',
    ),
    _OnboardPage(
      image: 'assets/images/onboarding_3.jpg',
      title: 'Handmade with Tradition',
      subtitle: 'Every item is crafted by skilled artisans with love',
      buttonLabel: 'Next',
    ),
    _OnboardPage(
      image: 'assets/images/onboarding_4.jpg',
      title: 'Join Zemanay Members',
      subtitle:
          'Exclusive access to new collections, member-only pricing, and unique pieces',
      buttonLabel: 'Start Now',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_page < pages.length - 1) {
      _controller.nextPage(
        duration: AppDesignSystem.durationMedium,
        curve: Curves.easeInOut,
      );
    } else {
      _setSeenAndNavigate();
    }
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
    final textColor = Colors.white;
    return Scaffold(
      backgroundColor: AppDesignSystem.darkBackground,
      body: SafeArea(
        child: Stack(
          children: [
            PageView.builder(
              controller: _controller,
              itemCount: pages.length,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (context, index) {
                final p = pages[index];
                // New layout: text occupies top area, image in bottom half with rounded container
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final height = constraints.maxHeight;
                    final topHeight = height * 0.45; // top area for texts
                    final bottomHeight = height - topHeight; // image area

                    // compute page offset for simple parallax
                    final page =
                        (_controller.hasClients && _controller.page != null)
                            ? _controller.page!
                            : _page.toDouble();
                    final delta = index - page;

                    return Column(
                      children: [
                        // Top: text content
                        SizedBox(
                          height: topHeight,
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              AppDesignSystem.spaceXL,
                              AppDesignSystem.spaceLG,
                              AppDesignSystem.spaceXL,
                              AppDesignSystem.spaceSM,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // small branded title
                                Text(
                                  'ZEMANAY',
                                  style: AppDesignSystem.titleLarge.copyWith(
                                    color: textColor.withValues(alpha: 0.9),
                                    letterSpacing: 2,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                // Page title with subtle animation (fade/translate)
                                Transform.translate(
                                  offset: Offset(delta * 24, 0),
                                  child: Opacity(
                                    opacity: (1 - delta.abs()).clamp(0.0, 1.0),
                                    child: Text(
                                      p.title,
                                      style: AppDesignSystem.displaySmall
                                          .copyWith(
                                            color: textColor,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Transform.translate(
                                  offset: Offset(delta * 18, 0),
                                  child: Opacity(
                                    opacity: (1 - delta.abs()).clamp(0.0, 1.0),
                                    child: Text(
                                      p.subtitle,
                                      style: AppDesignSystem.bodyLarge.copyWith(
                                        color: textColor.withValues(alpha: 0.9),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Bottom: image area in rounded container with parallax
                        SizedBox(
                          height: bottomHeight,
                          child: ClipPath(
                            clipper: _TopCurveClipper(),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                // Parallax + subtle scale transform for image (full-width)
                                Transform.translate(
                                  offset: Offset(delta * 60, 0),
                                  child: Transform.scale(
                                    scale: (1 - delta.abs() * 0.05).clamp(
                                      0.95,
                                      1.0,
                                    ),
                                    child: Image.asset(
                                      p.image,
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                      height: double.infinity,
                                    ),
                                  ),
                                ),

                                // Soft bottom gradient to improve contrast for CTAs
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: 0,
                                  height: bottomHeight * 0.5,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.transparent,
                                          Colors.black.withValues(alpha: 0.55),
                                        ],
                                        stops: const [0.0, 1.0],
                                      ),
                                    ),
                                  ),
                                ),

                                // Bottom controls: horizontal page indicators on the left
                                // and CTA button on the right (same horizontal line)
                                Positioned(
                                  left: 20,
                                  right: 20,
                                  bottom: 20,
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      // Horizontal indicators
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: List.generate(pages.length, (
                                          i,
                                        ) {
                                          final selected = _page == i;
                                          return AnimatedContainer(
                                            duration:
                                                AppDesignSystem.durationFast,
                                            margin: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                            ),
                                            width: selected ? 28 : 8,
                                            height: 8,
                                            decoration: BoxDecoration(
                                              color: Colors.white.withValues(
                                                alpha: selected ? 0.95 : 0.35,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    AppDesignSystem.radiusFull,
                                                  ),
                                            ),
                                          );
                                        }),
                                      ),

                                      // CTA button (right)
                                      ElevatedButton.icon(
                                        onPressed: _next,
                                        icon: Icon(
                                          _page == pages.length - 1
                                              ? Icons.check
                                              : Icons.arrow_forward,
                                          color: Colors.white,
                                        ),
                                        label: Text(p.buttonLabel),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppDesignSystem.warmBrown,
                                          foregroundColor: Colors.white,
                                          elevation: 8,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 18,
                                            vertical: 14,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              AppDesignSystem.radiusFull,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
            // Skip button top-right
            Positioned(
              right: AppDesignSystem.spaceMD,
              top: AppDesignSystem.spaceMD,
              child: TextButton(
                onPressed: _setSeenAndNavigate,
                style: TextButton.styleFrom(foregroundColor: Colors.white70),
                child: const Text('Skip'),
              ),
            ),
          ],
        ),
      ),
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

// Custom clipper that cuts a smooth curve at the top of the image area
class _TopCurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    // Start at top-left
    path.moveTo(0, 40);
    // curve down a bit into the content using quadratic beziers
    path.quadraticBezierTo(size.width * 0.25, 0, size.width * 0.5, 18);
    path.quadraticBezierTo(size.width * 0.75, 36, size.width, 20);
    // Right side down to bottom-right
    path.lineTo(size.width, size.height);
    // Bottom-left
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
