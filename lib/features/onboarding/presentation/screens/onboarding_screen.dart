import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  static const routeName = '/onboarding';

  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  final int _totalPages = 4;

  final List<OnboardingPage> _pages = [
    OnboardingPage(
      title: "Welcome to Zemen",
      description: "Discover amazing products from top brands with exclusive deals and fast delivery.",
      imagePath: "assets/images/onboarding_1.png",
      icon: Icons.shopping_bag,
      primaryColor: Colors.blue,
    ),
    OnboardingPage(
      title: "Smart Shopping",
      description: "AI-powered recommendations, advanced search filters, and personalized deals just for you.",
      imagePath: "assets/images/onboarding_2.png", 
      icon: Icons.smart_toy,
      primaryColor: Colors.purple,
    ),
    OnboardingPage(
      title: "Secure Payments",
      description: "Multiple payment options with bank-level security. Shop with confidence and convenience.",
      imagePath: "assets/images/onboarding_3.png",
      icon: Icons.security,
      primaryColor: Colors.green,
    ),
    OnboardingPage(
      title: "Fast Delivery",
      description: "Lightning-fast delivery with real-time tracking. Get your orders when you need them.",
      imagePath: "assets/images/onboarding_4.png",
      icon: Icons.local_shipping,
      primaryColor: Colors.orange,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Skip button
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _skip,
                    child: Text(
                      'Skip',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            // Page content
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _totalPages,
                onPageChanged: (index) {
                  setState(() {
                    _currentPage = index;
                  });
                },
                itemBuilder: (context, index) {
                  return _buildPage(_pages[index]);
                },
              ),
            ),
            
            // Page indicator and navigation
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // Page indicator
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_totalPages, (index) {
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: _currentPage == index ? 32 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _currentPage == index
                              ? _pages[_currentPage].primaryColor
                              : Colors.grey[300],
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 32),
                  
                  // Navigation buttons
                  Row(
                    children: [
                      // Back button
                      if (_currentPage > 0) ...[
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _previousPage,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              side: BorderSide(color: _pages[_currentPage].primaryColor),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              'Back',
                              style: TextStyle(
                                color: _pages[_currentPage].primaryColor,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                      ],
                      
                      // Next/Get Started button
                      Expanded(
                        flex: _currentPage > 0 ? 1 : 1,
                        child: ElevatedButton(
                          onPressed: _currentPage == _totalPages - 1 ? _getStarted : _nextPage,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _pages[_currentPage].primaryColor,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            _currentPage == _totalPages - 1 ? 'Get Started' : 'Next',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPage(OnboardingPage page) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Icon with animated container
          AnimatedContainer(
            duration: const Duration(milliseconds: 600),
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: page.primaryColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              page.icon,
              size: 60,
              color: page.primaryColor,
            ),
          ),
          const SizedBox(height: 48),
          
          // Title
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: Text(
              page.title,
              key: ValueKey(page.title),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ),
          const SizedBox(height: 24),
          
          // Description
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: Text(
              page.description,
              key: ValueKey(page.description),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Colors.grey[600],
                height: 1.5,
              ),
            ),
          ),
          
          // Feature highlights for specific pages
          if (_currentPage == 1) ...[
            const SizedBox(height: 32),
            _buildFeatureHighlights([
              'AI-powered recommendations',
              'Advanced search filters',
              'Price comparison tools',
              'Personalized deals',
            ], page.primaryColor),
          ] else if (_currentPage == 2) ...[
            const SizedBox(height: 32),
            _buildFeatureHighlights([
              'Credit/Debit cards',
              'PayPal integration', 
              'Bank transfers',
              '256-bit encryption',
            ], page.primaryColor),
          ] else if (_currentPage == 3) ...[
            const SizedBox(height: 32),
            _buildFeatureHighlights([
              'Same-day delivery',
              'Real-time tracking',
              'Free shipping over \$50',
              'Easy returns',
            ], page.primaryColor),
          ],
        ],
      ),
    );
  }

  Widget _buildFeatureHighlights(List<String> features, Color color) {
    return Column(
      children: features.map((feature) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle, color: color, size: 20),
            const SizedBox(width: 8),
            Text(
              feature,
              style: TextStyle(
                color: Colors.grey[700],
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      )).toList(),
    );
  }

  void _nextPage() {
    if (_currentPage < _totalPages - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _skip() async {
    await _markOnboardingComplete();
    _navigateToApp();
  }

  void _getStarted() async {
    await _markOnboardingComplete();
    _navigateToApp();
  }

  Future<void> _markOnboardingComplete() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_complete', true);
  }

  void _navigateToApp() {
    Navigator.of(context).pushReplacementNamed('/home');
  }
}

class OnboardingPage {
  final String title;
  final String description;
  final String imagePath;
  final IconData icon;
  final Color primaryColor;

  OnboardingPage({
    required this.title,
    required this.description,
    required this.imagePath,
    required this.icon,
    required this.primaryColor,
  });
}

// Onboarding service to check if onboarding is complete
class OnboardingService {
  static Future<bool> isOnboardingComplete() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('onboarding_complete') ?? false;
  }

  static Future<void> resetOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_complete', false);
  }
}