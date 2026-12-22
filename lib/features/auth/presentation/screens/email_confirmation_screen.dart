import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/shared/widgets/auth_brand_header.dart';
import 'package:zemen/features/auth/services/auth_service.dart';

final logger = Logger();

class EmailConfirmationScreen extends ConsumerStatefulWidget {
  final String email;
  final bool isSeller;
  final bool isInvitation;

  const EmailConfirmationScreen({
    super.key,
    required this.email,
    this.isSeller = false,
    this.isInvitation = false,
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
    if (_isResending) return;
    setState(() => _isResending = true);

    var sent = false;
    try {
      sent = await ref
          .read(authServiceProvider.notifier)
          .resendSignupConfirmation(widget.email);
    } catch (error, stackTrace) {
      logger.w(
        'Unable to resend signup confirmation',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      if (mounted) {
        setState(() => _isResending = false);
      }
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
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
          padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.getResponsivePadding(context).left, vertical: 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.getResponsivePadding(context).left, vertical: 24),
                decoration: BoxDecoration(
                  color: AppDesignSystem.surface,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 30,
                      offset: const Offset(0, 12),
                    ),
                  ],
                  border: Border.all(
                    color: AppDesignSystem.warmGold.withValues(alpha: 0.28),
                  ),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const AuthBrandHeader(),
                      const SizedBox(height: 8),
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
                        widget.isInvitation
                            ? 'Seller invitation sent'
                            : 'Verify Your Email Address',
                        style: AppDesignSystem.headlineMedium.copyWith(
                          color: AppDesignSystem.onBackground,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        widget.isInvitation
                            ? 'An account invitation has been sent to'
                            : "We've sent a verification link to",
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
                          widget.isInvitation
                              ? 'The seller should open the invitation email and follow its link to activate the account and choose a password. If it is not visible, check the spam or junk folder.'
                              : "To complete your ${widget.isSeller ? 'seller' : 'MUDAY'} account setup, open the email and select the verification link. If you don't see the message, please check your spam or junk folder.",
                          style: AppDesignSystem.bodyMedium.copyWith(
                            color: AppDesignSystem.onSurfaceVariant,
                            height: 1.5,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 36),
                      if (!widget.isInvitation)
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
                      if (!widget.isInvitation)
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
