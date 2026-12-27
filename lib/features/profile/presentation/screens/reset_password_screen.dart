
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/design/muday_brand_tokens.dart';
import 'package:zemen/shared/widgets/auth_brand_header.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  ConsumerState<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isSaving = false;
  bool _obscureCurrentPassword = true;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _changePassword() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final updated = await ref
          .read(authServiceProvider.notifier)
          .updatePassword(
            _newPasswordController.text,
            currentPassword: _currentPasswordController.text.isEmpty ? null : _currentPasswordController.text,
          );

      if (!mounted) return;

      if (updated) {
        _currentPasswordController.clear();
        _newPasswordController.clear();
        _confirmPasswordController.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Password updated successfully')),
        );
        context.pop();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to update password')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update your password. Check your current password and connection, then try again.')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authServiceProvider);
    final user = authState.user;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tint = isDark ? MudayBrandTokens.champagne : MudayBrandTokens.antiqueGold;
    final fill = tint.withValues(alpha: isDark ? 0.13 : 0.12);

    if (user == null) {
      return Scaffold(
        backgroundColor: AppDesignSystem.background,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: const Text('Password & Security'),
        ),
        body: Center(
          child: authState.isLoading || authState.isPasswordRecovery
              ? const CircularProgressIndicator()
              : const Text('Sign in first to change your password.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context),
            Expanded(
              child: ListView(
                padding: EdgeInsets.symmetric(
                  horizontal: WebLayout.isDesktopWeb(context) ? 40 : 20,
                  vertical: 20,
                ),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: fill,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: tint.withValues(alpha: 0.20)),
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: tint.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                    child: Icon(Icons.lock_reset_rounded, color: AppDesignSystem.warmGold, size: 25),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('Password & Security',
                                          style: AppDesignSystem.titleLarge.copyWith(
                                            color: AppDesignSystem.heading,
                                            fontWeight: FontWeight.w900,
                                          )),
                                        const SizedBox(height: 3),
                                        Text('Update the password for ${user.email}.',
                                          style: AppDesignSystem.bodySmall.copyWith(
                                            color: AppDesignSystem.onSurfaceSecondary,
                                          )),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 24),
                              _buildField(
                                controller: _currentPasswordController,
                                label: 'Current password',
                                obscureText: _obscureCurrentPassword,
                                onToggleObscure: () => setState(() => _obscureCurrentPassword = !_obscureCurrentPassword),
                                validator: (_) => null,
                              ),
                              const SizedBox(height: 7),
                              Text(
                                'If you signed in with Google or Apple and have not set a password yet, leave this field blank.',
                                style: AppDesignSystem.bodySmall.copyWith(
                                  color: AppDesignSystem.onSurfaceSecondary,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 22),
                              _buildField(
                                controller: _newPasswordController,
                                label: 'New password',
                                obscureText: _obscureNewPassword,
                                onToggleObscure: () => setState(() => _obscureNewPassword = !_obscureNewPassword),
                                validator: (value) {
                                  final text = value ?? '';
                                  if (text.isEmpty) return 'Enter a new password';
                                  if (text.length < 8) return 'Use at least 8 characters';
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),
                              _buildField(
                                controller: _confirmPasswordController,
                                label: 'Confirm new password',
                                obscureText: _obscureConfirmPassword,
                                onToggleObscure: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                                validator: (value) {
                                  if ((value ?? '').isEmpty) return 'Confirm your new password';
                                  if (value != _newPasswordController.text) return 'The passwords do not match';
                                  return null;
                                },
                              ),
                              const SizedBox(height: 24),
                              SizedBox(
                                width: double.infinity,
                                height: 52,
                                child: ElevatedButton(
                                  onPressed: _isSaving ? null : _changePassword,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppDesignSystem.warmGold,
                                    foregroundColor: Colors.black,
                                    disabledBackgroundColor: AppDesignSystem.warmGold.withValues(alpha: 0.45),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                    elevation: 0,
                                  ),
                                  child: _isSaving
                                      ? const SizedBox(width: 20, height: 20,
                                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                                      : const Text('SAVE NEW PASSWORD',
                                          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (WebLayout.isDesktopWeb(context)) ...[
                    const SizedBox(height: 48),
                    const WebFooter(),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        onPressed: () => context.pop(),
        icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppDesignSystem.heading, size: 20),
      ),
      centerTitle: true,
      title: Text('PASSWORD & SECURITY',
        style: AppDesignSystem.titleMedium.copyWith(
          color: AppDesignSystem.heading,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.5,
        )),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String? Function(String?) validator,
    bool obscureText = false,
    VoidCallback? onToggleObscure,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tint = isDark ? MudayBrandTokens.champagne : MudayBrandTokens.antiqueGold;
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      validator: validator,
      autocorrect: false,
      enableSuggestions: false,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: onToggleObscure == null ? null : IconButton(
          tooltip: obscureText ? 'Show password' : 'Hide password',
          onPressed: onToggleObscure,
          icon: Icon(obscureText ? Icons.visibility_outlined : Icons.visibility_off_outlined),
        ),
        filled: true,
        fillColor: tint.withValues(alpha: isDark ? 0.10 : 0.09),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: tint.withValues(alpha: 0.55), width: 1.2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AppDesignSystem.error.withValues(alpha: 0.7)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AppDesignSystem.error),
        ),
      ),
    );
  }
}
