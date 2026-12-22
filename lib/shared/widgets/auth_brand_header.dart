import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';

/// Shared, responsive Muday identity used by every authentication surface.
class AuthBrandHeader extends StatelessWidget {
  const AuthBrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 380;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: compact ? 16 : 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: compact ? 68 : 78,
            height: compact ? 68 : 78,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF111111),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: AppDesignSystem.primary.withValues(alpha: 0.72),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Image.asset(
              'assets/images/app_icon.png',
              fit: BoxFit.contain,
              semanticLabel: 'Muday',
              errorBuilder: (context, error, stackTrace) => const Center(
                child: Text(
                  'M',
                  style: TextStyle(
                    color: Color(0xFFD8AC5D),
                    fontFamily: 'serif',
                    fontSize: 42,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'MUDAY',
            style: TextStyle(
              color: AppDesignSystem.heading,
              fontFamily: 'serif',
              fontSize: compact ? 25 : 28,
              fontWeight: FontWeight.w700,
              letterSpacing: 4.2,
              height: 1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'ROOTED IN CULTURE, WORN WITH PRIDE',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppDesignSystem.primary,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}
