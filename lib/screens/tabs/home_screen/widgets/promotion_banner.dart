import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/utils/responsive_layout.dart';

class PromotionBanner extends StatelessWidget {
  final String title;
  final String subtitle;
  final String buttonText;
  final String routePath;
  final Color backgroundColor;
  
  const PromotionBanner({
    super.key,
    required this.title,
    required this.subtitle,
    required this.buttonText,
    required this.routePath,
    this.backgroundColor = const Color(0xFFf9a8ba), // Default pink background
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = context.isMobile;
    final isTablet = context.isTablet;
    final isDesktop = context.isDesktop;
    
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        vertical: isMobile ? 24 : (isTablet ? 32 : 40),
        horizontal: isMobile ? 16 : (isTablet ? 24 : 32)
      ),
      color: backgroundColor,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: isDesktop ? 1200 : double.infinity,
          ),
          child: Column(
            children: [
              Text(
                title,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                  fontSize: context.responsiveFontSize(16),
                ),
              ),
              SizedBox(height: isMobile ? 8 : 12),
              Text(
                subtitle,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: context.responsiveFontSize(28),
                ),
              ),
              SizedBox(height: isMobile ? 16 : 24),
              OutlinedButton(
                onPressed: () => context.push(routePath),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.white, width: 1),
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(
                    horizontal: isMobile ? 32 : 48, 
                    vertical: isMobile ? 12 : 16
                  ),
                ),
                child: Text(
                  buttonText, 
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: context.responsiveFontSize(14),
                  )
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}