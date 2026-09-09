import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';
import 'package:zemen/core/design/app_design_system.dart';

final logger = Logger();

class EmailConfirmationScreen extends StatefulWidget {
  final String email;
  final bool isSeller;

  const EmailConfirmationScreen({
    super.key,
    required this.email,
    this.isSeller = false,
  });

  @override
  State<EmailConfirmationScreen> createState() =>
      _EmailConfirmationScreenState();
}

class _EmailConfirmationScreenState
    extends State<EmailConfirmationScreen> {
  @override
  void initState() {
    super.initState();
    logger.i(
      'EmailConfirmationScreen initialized with email: ${widget.email}, isSeller: ${widget.isSeller}',
    );
  }

  @override
  void dispose() {
    logger.i('EmailConfirmationScreen disposing');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.email_outlined,
                      size: 80,
                      color: AppDesignSystem.primary,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    'Verify Your Email Address',
                    style: AppDesignSystem.headlineMedium.copyWith(
                      color: AppDesignSystem.onBackground,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "We've sent a verification link to",
                    style: AppDesignSystem.bodyMedium.copyWith(
                      color: AppDesignSystem.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppDesignSystem.outline.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Text(
                      widget.email,
                      style: AppDesignSystem.titleSmall.copyWith(
                        color: AppDesignSystem.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      "To complete your ${widget.isSeller ? 'seller' : 'MUDAY'} account setup, open the email and select the verification link. If you don't see the message, please check your spam or junk folder.",
                      style: AppDesignSystem.bodyMedium.copyWith(
                        color: AppDesignSystem.onSurfaceVariant,
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 48),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: () {
                        context.goNamed('login');
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppDesignSystem.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Got it',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () {
                      context.pop();
                    },
                    child: Text(
                      'Back to Registration',
                      style: TextStyle(
                        color: AppDesignSystem.primary,
                        fontWeight: FontWeight.w500,
                      ),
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
