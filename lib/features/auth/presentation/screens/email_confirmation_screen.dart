import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/auth/services/auth_service.dart';

final logger = Logger();

class EmailConfirmationScreen extends ConsumerStatefulWidget {
  final String email;
  final bool isSeller;

  const EmailConfirmationScreen({
    super.key,
    required this.email,
    this.isSeller = false,
  });

  @override
  ConsumerState<EmailConfirmationScreen> createState() =>
      _EmailConfirmationScreenState();
}

class _EmailConfirmationScreenState
    extends ConsumerState<EmailConfirmationScreen> {
  bool _isResending = false;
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

  Future<void> _resendConfirmation() async {
    setState(() => _isResending = true);
    final sent = await ref
        .read(authServiceProvider.notifier)
        .resendSignupConfirmation(widget.email);
    if (!mounted) return;
    setState(() => _isResending = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          sent
              ? 'A new verification email has been sent.'
              : 'We could not resend the email. Please try again shortly.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
                decoration: BoxDecoration(
                  color: AppDesignSystem.surface,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                  border: Border.all(
                    color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                  ),
                ),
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
                          size: 72,
                          color: AppDesignSystem.primary,
                        ),
                      ),
                      const SizedBox(height: 28),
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
                          color: AppDesignSystem.backgroundVariant,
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
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          "To complete your ${widget.isSeller ? 'seller' : 'MUDAY'} account setup, open the email and select the verification link. If you don't see the message, please check your spam or junk folder.",
                          style: AppDesignSystem.bodyMedium.copyWith(
                            color: AppDesignSystem.onSurfaceVariant,
                            height: 1.5,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 36),
                      TextButton.icon(
                        onPressed: _isResending ? null : _resendConfirmation,
                        icon: _isResending
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.refresh_rounded),
                        label: Text(
                          _isResending ? 'Sending...' : 'Resend verification email',
                        ),
                      ),
                      const SizedBox(height: 16),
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
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Got it',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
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
        ),
      ),
    );
  }
}
