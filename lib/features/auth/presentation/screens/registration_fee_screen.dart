import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/payment/telebirr_service.dart';
import '../../../../shared/presentation/screens/legal_document_screen.dart';
import '../../services/auth_service.dart';

class RegistrationFeeScreen extends ConsumerStatefulWidget {
  final double feeAmount;
  final bool showRegistrationSuccess;
  final bool isModalBottomSheet;

  const RegistrationFeeScreen({
    super.key,
    this.feeAmount = 9.99, // Default registration fee
    this.showRegistrationSuccess = false,
    this.isModalBottomSheet = false,
  });

  @override
  ConsumerState<RegistrationFeeScreen> createState() =>
      _RegistrationFeeScreenState();
}

class _RegistrationFeeScreenState extends ConsumerState<RegistrationFeeScreen> {
  static const Color _surface = Color(0xFFFEF9E9);
  static const Color _onSurface = Color(0xFF1D1C12);
  static const Color _onSurfaceVariant = Color(0xFF59413F);
  static const Color _surfaceContainerLow = Color(0xFFF8F4E4);
  static const Color _surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color _surfaceContainerHigh = Color(0xFFECE8D8);
  static const Color _primary = Color(0xFF7E000F);
  static const Color _primaryContainer = Color(0xFFA11E22);
  static const Color _secondary = Color(0xFF3C6934);
  static const Color _secondaryContainer = Color(0xFFBAEDAB);
  static const Color _tertiary = Color(0xFF735C00);
  static const Color _onSecondaryContainer = Color(0xFF406D38);
  static const Color _outlineVariant = Color(0xFFE1BFBB);

  bool _isProcessing = false;
  bool _isTelebirrLoading = false;
  String? _errorMessage;

  Future<void> _processTelebirrPayment() async {
    setState(() {
      _isTelebirrLoading = true;
      _errorMessage = null;
    });

    try {
      final authState = ref.read(authServiceProvider);
      final userId = authState.user?.id;
      if (userId == null) throw Exception('User not found');

      final result = await TelebirrService.instance.processZemenPayment(
        orderId: 'REG-$userId',
        amount: widget.feeAmount,
        subject: 'Zemen Registration Fee',
      );

      if (result == TelebirrPayResult.success) {
        if (mounted) {
          _showPaymentConfirmationDialog();
        }
      } else if (result == TelebirrPayResult.appNotInstalled) {
        if (mounted) {
          setState(() {
            _errorMessage = 'Telebirr app is not installed on your device.';
          });
        }
      } else if (result == TelebirrPayResult.cancel) {
        if (mounted) {
          setState(() {
            _errorMessage = 'Payment was cancelled.';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().contains('Exception:') 
              ? e.toString().replaceAll('Exception:', '').trim()
              : 'Failed to create Telebirr payment request. Please check your internet connection or server settings.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isTelebirrLoading = false;
        });
      }
    }
  }

  void _showPaymentConfirmationDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Payment Initiated'),
        content: const Text(
          'Please complete the payment in the Telebirr app/page. Once done, click confirm to verify your payment status.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              _processPayment(paymentMethod: 'telebirr'); // Pass payment method
            },
            child: const Text('Confirm Payment'),
          ),
        ],
      ),
    );
  }

  Future<void> _processPayment({String? paymentMethod}) async {
    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    try {
      // Call the method to mark registration fee as paid
      final authService = ref.read(authServiceProvider.notifier);
      final success = await authService.markRegistrationFeePaid(
        paymentMethod: paymentMethod,
      );

      if (success && mounted) {
        // Show success message and navigate to home
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Registration fee paid successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        // Navigate to home after a short delay
        await Future.delayed(const Duration(milliseconds: 500));
        if (mounted) {
          if (widget.isModalBottomSheet) {
            Navigator.of(context).pop(true);
          } else {
            context.go('/');
          }
        }
      } else if (mounted) {
        setState(() {
          _errorMessage = 'Payment failed. Please try again.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'An error occurred: ${e.toString()}';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  /* Future<void> _openLink(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open link right now.')),
      );
    }
  } */

  Future<void> _continueWithoutPayment() async {
    final shouldContinue = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Continue Without Payment?'),
          content: const Text(
            'You can continue to the app now, but full access features will stay limited until you complete payment.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Continue'),
            ),
          ],
        );
      },
    );

    if (shouldContinue != true || !mounted) {
      return;
    }

    final authService = ref.read(authServiceProvider.notifier);
    final success = await authService.continueWithoutRegistrationFee();
    if (!mounted) return;

    if (success) {
      if (widget.isModalBottomSheet) {
        Navigator.of(context).pop(true);
      } else {
        context.go('/');
      }
      return;
    }

    setState(() {
      _errorMessage = 'Unable to continue right now. Please try again.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _surface,
      body: SafeArea(
        child: DefaultTextStyle(
          style: GoogleFonts.manrope(color: _onSurface, fontSize: 14),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
                Center(
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: _surfaceContainerHigh,
                      shape: BoxShape.circle,
                    ),
                    padding: const EdgeInsets.all(12),
                    child: ClipOval(
                      child: Image.network(
                        'https://lh3.googleusercontent.com/aida-public/AB6AXuCI4W1OjMu2OJAb4Ag2CLV4kc0_3D8Y3bUR0-WSmEUBL-t0YDUEAe-n80S_YSESQ3AYGvDW57Kff0_92DOinxVBSPO7_A9HfEE_g9-UVg4OrwZyv60CSLepP5ICX455XCpQedQjY-rGNQieLKy3j6rJcO2LXvkQP0PdPTmMouzJUGSjOUrNI_MEl1IeHkm-4SJnTgutsTGasSCRh-Vf4KJP3ttLPeXgf6Zhf9RviMQPXXUH2wdtLpYzf0Udli07XBdeZkkZActv1zY',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Direct Access to Zemen',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.notoSerif(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    color: _primary,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    'Chat, negotiate, and buy directly from trusted Zemen sellers.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.manrope(
                      fontSize: 16,
                      color: _onSurfaceVariant,
                      height: 1.3,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _benefitTile(
                  borderColor: _secondary,
                  icon: Icons.grid_view_outlined,
                  iconColor: _secondary,
                  title: 'Browse all Products',
                  description: 'Explore our full catalog of authentic items.',
                ),
                const SizedBox(height: 8),
                _benefitTile(
                  borderColor: _primary,
                  icon: Icons.forum_outlined,
                  iconColor: _tertiary,
                  title: 'Direct Chat',
                  description: 'Chat directly with sellers of any product.',
                ),
                const SizedBox(height: 8),
                _benefitTile(
                  borderColor: _secondary,
                  icon: Icons.draw_outlined,
                  iconColor: _secondary,
                  title: 'Custom Items',
                  description: 'Order any custom items of your choice.',
                ),
                const SizedBox(height: 8),
                _benefitTile(
                  borderColor: _tertiary,
                  icon: Icons.auto_awesome_outlined,
                  iconColor: _tertiary,
                  title: 'Exclusives',
                  description: 'Access member-only features.',
                ),
                const SizedBox(height: 8),
                _benefitTile(
                  borderColor: _primary,
                  icon: Icons.verified_user_outlined,
                  iconColor: _primary,
                  title: 'Verified Integrity',
                  description: 'Buy from verified sellers.',
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: _surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(12),
                    border: const Border(
                      top: BorderSide(color: _primaryContainer, width: 2),
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1A000000),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.topRight,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: _secondaryContainer,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'YEARLY',
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w700,
                              color: _onSecondaryContainer,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text(
                            '\$9.99',
                            style: TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w700,
                              color: _onSurface,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            '/ year',
                            style: TextStyle(
                              fontSize: 12,
                              color: _onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Affordable local pricing',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10,
                          color: _tertiary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _telebirrButton(),
                      const SizedBox(height: 12),
                      _unlockButton(),
                      const SizedBox(height: 10),
                      const Text(
                        'JOIN 12,400+ MEMBERS',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 9,
                          color: _onSurfaceVariant,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 46,
                  child: OutlinedButton(
                    onPressed: _isProcessing ? null : _continueWithoutPayment,
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: _outlineVariant.withValues(alpha: 0.9),
                      ),
                      backgroundColor: _surfaceContainerLow,
                      foregroundColor: _onSurface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      'Continue Without Payment',
                      style: GoogleFonts.manrope(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFDAD6),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFBA1A1A)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Color(0xFFBA1A1A),
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(
                              color: Color(0xFF93000A),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                  decoration: BoxDecoration(
                    color: _surfaceContainerLow,
                    border: Border(
                      top: BorderSide(
                        color: _outlineVariant.withValues(alpha: 0.2),
                      ),
                    ),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Payment will be charged to your account at purchase. Subscriptions auto-renew unless canceled 24h prior. Manage settings anytime.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 9,
                          color: _tertiary,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 16,
                        runSpacing: 6,
                        alignment: WrapAlignment.center,
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const LegalDocumentScreen(
                                  assetPath: 'assets/legal/terms_of_service.md',
                                  title: 'Terms of Service',
                                ),
                              ),
                            ),
                            child: Text(
                              'Terms of Service'.toUpperCase(),
                              style: TextStyle(
                                fontSize: 8,
                                color: _tertiary.withValues(alpha: 0.6),
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.6,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const LegalDocumentScreen(
                                  assetPath: 'assets/legal/privacy_policy.md',
                                  title: 'Privacy Policy',
                                ),
                              ),
                            ),
                            child: Text(
                              'Privacy Policy'.toUpperCase(),
                              style: TextStyle(
                                fontSize: 8,
                                color: _tertiary.withValues(alpha: 0.6),
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.6,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '© 2024 Zemen'.toUpperCase(),
                        style: TextStyle(
                          fontSize: 8,
                          color: _tertiary.withValues(alpha: 0.6),
                          letterSpacing: 0.8,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _benefitTile({
    required Color borderColor,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
        border: Border(left: BorderSide(color: borderColor, width: 4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 24, color: iconColor),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.notoSerif(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 11,
                    color: _onSurfaceVariant,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _telebirrButton() {
    return SizedBox(
      height: 50,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isTelebirrLoading ? null : _processTelebirrPayment,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF00AEEF), // Telebirr blue
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFF00AEEF).withValues(alpha: 0.6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          elevation: 2,
        ),
        child: _isTelebirrLoading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.phone_android),
                  SizedBox(width: 12),
                  Text(
                    'Pay with Telebirr',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _unlockButton() {
    return SizedBox(
      height: 50,
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [_primary, _primaryContainer, _primary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(8),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 6,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _isProcessing
                ? null
                : () => _processPayment(paymentMethod: 'test_unlock'),
            borderRadius: BorderRadius.circular(8),
            child: Center(
              child: _isProcessing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text(
                      'Unlock Full Access',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
