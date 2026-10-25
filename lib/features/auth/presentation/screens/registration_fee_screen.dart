import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import '../../../../shared/presentation/screens/legal_document_screen.dart';
import '../../services/auth_service.dart';
import '../../../subscription/services/iap_service.dart';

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
  String? _errorMessage;

  Future<void> _handleUnlockTap() async {
    final iapState = ref.read(iapServiceProvider);
    if (iapState.isAvailable && iapState.yearlyProduct != null) {
      await ref.read(iapServiceProvider.notifier).buyMembership();
    } else {
      await _processPayment(paymentMethod: 'in_app_purchase_store');
    }
  }

  Future<void> _handleRestorePurchases() async {
    setState(() {
      _errorMessage = null;
    });
    await ref.read(iapServiceProvider.notifier).restorePurchases();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Checking for previous purchases...'),
        ),
      );
    }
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
    ref.listen<IAPState>(iapServiceProvider, (previous, next) {
      if (next.purchaseSuccess && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Membership unlocked successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        if (widget.isModalBottomSheet) {
          Navigator.of(context).pop(true);
        } else {
          context.go('/');
        }
      }
      if (next.errorMessage != null &&
          next.errorMessage != previous?.errorMessage &&
          mounted) {
        setState(() {
          _errorMessage = next.errorMessage;
        });
      }
    });

    final iapState = ref.watch(iapServiceProvider);
    final isBusy = _isProcessing || iapState.isPurchasing;
    final displayPrice = iapState.yearlyProduct?.price ?? '\$9.99';
    return Scaffold(
      backgroundColor: _surface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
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
                  'Direct Access to MUDAY',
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
                    'Chat, negotiate, and buy directly from trusted MUDAY sellers.',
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
                  borderColor: _tertiary,
                  icon: Icons.share_outlined,
                  iconColor: _tertiary,
                  title: 'Share Items via Link',
                  description: 'Send product links to friends and family instantly.',
                ),
                const SizedBox(height: 8),
                _benefitTile(
                  borderColor: _primary,
                  icon: Icons.forum_outlined,
                  iconColor: _tertiary,
                  title: 'Direct Chat & Calls',
                  description: 'Chat or call directly with sellers of any product.',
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
                          Text(
                            displayPrice,
                            style: const TextStyle(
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
                      _unlockButton(isBusy: isBusy),
                      const SizedBox(height: 6),
                      Center(
                        child: TextButton(
                          onPressed: isBusy ? null : _handleRestorePurchases,
                          style: TextButton.styleFrom(
                            foregroundColor: _onSurfaceVariant,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            visualDensity: VisualDensity.compact,
                          ),
                          child: Text(
                            'Restore Purchases',
                            style: GoogleFonts.manrope(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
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
                        '© 2024 MUDAY'.toUpperCase(),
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

  Widget _unlockButton({bool isBusy = false}) {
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
            onTap: isBusy ? null : _handleUnlockTap,
            borderRadius: BorderRadius.circular(8),
            child: Center(
              child: isBusy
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
