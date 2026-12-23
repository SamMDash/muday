import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/localization/app_localizations.dart';
import 'package:zemen/app/theme/theme_provider.dart';
import 'package:zemen/core/services/analytics/analytics_service.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/auth/presentation/widgets/registration_fee_modal_sheet.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _privacyChoicesEnabled = true;
  bool _isSavingPrivacyPreference = false;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _loadPrivacyPreference();
  }


  /// Format bytes to human readable
  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authServiceProvider);
    final isDesktop = WebLayout.isDesktopWeb(context);

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSettingsIntro(),
        _buildSectionLabel(context, 'Account'),
        _buildSettingsGroup([
          _buildSettingItem(
            icon: Icons.person_outline_rounded,
            title: 'Personal information',
            subtitle: 'Manage your profile and personal details',
            onTap: () => context.push('/my-info'),
          ),
          _buildSettingItem(
            icon: Icons.lock_outline_rounded,
            title: 'Password & security',
            subtitle: 'Update your account password',
            onTap: () => context.push('/reset-password'),
          ),
          _buildSettingItem(
            icon: Icons.location_on_outlined,
            title: 'Saved addresses',
            subtitle: 'Manage your delivery locations',
            onTap: () {
              if (authState.hasLimitedAccess || authState.pendingRegistrationFee) {
                showRegistrationFeeModalSheet(context);
                return;
              }
              context.push('/addresses');
            },
          ),
        ]),
        _buildSectionLabel(context, 'Appearance'),
        _buildSettingsGroup([
          Padding(
            padding: EdgeInsets.fromLTRB(AppDesignSystem.getResponsivePadding(context).left, 14, AppDesignSystem.getResponsivePadding(context).left, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _buildSettingIcon(Icons.palette_outlined),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Display theme', style: AppDesignSystem.labelLarge.copyWith(
                            color: AppDesignSystem.heading, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text('Choose how MUDAY looks on your device',
                            style: AppDesignSystem.bodySmall.copyWith(
                              color: AppDesignSystem.onSurfaceSecondary)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ThemeModeSelector(alignment: MainAxisAlignment.start),
              ],
            ),
          ),
        ]),
        if (authState.isAuthenticated) ...[
          _buildSectionLabel(context, 'Privacy & safety'),
          _buildSettingsGroup([
            _buildSettingItem(
              icon: Icons.block_rounded,
              title: 'Blocked accounts',
              subtitle: 'Review blocked users and restore access',
              onTap: () => context.push('/blocked-accounts'),
            ),
          ]),
        ],
        _buildSectionLabel(context, AppLocalization.of(context)!.language),
        _buildSettingsGroup([
          _buildSettingItem(
            icon: Icons.language_rounded,
            title: AppLocalization.of(context)!.language,
            subtitle: _selectedLanguageLabel(
              context,
              ref.watch(appLocaleProvider),
            ),
            onTap: _showLanguagePicker,
          ),
        ]),
        _buildSectionLabel(context, 'Preferences'),
        _buildSettingsGroup([
          _buildSettingItem(
            icon: Icons.notifications_none_rounded,
            title: 'Push notifications',
            subtitle: 'Choose which alerts and updates you receive',
            onTap: () => context.push('/push-notifications'),
          ),
          _buildSettingItem(
            icon: Icons.phonelink_lock_outlined,
            title: 'Screen capture protection',
            subtitle: 'Review the screen-capture protection demo',
            onTap: () => context.push('/screen-capture-protection-demo'),
          ),
        ]),
        _buildSectionLabel(context, 'Privacy'),
        _buildPrivacyCard(),
        if (authState.isAuthenticated) ...[
          _buildSectionLabel(context, 'Account actions'),
          _buildSettingsGroup([
            _buildSettingItem(
              icon: Icons.devices_rounded,
              title: 'Sign out everywhere',
              subtitle: 'Revoke active sessions on all your devices and browsers',
              onTap: _isProcessing ? () {} : _handleSignOutEverywhere,
              trailing: _isProcessing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.chevron_right_rounded, size: 21),
            ),
            _buildSettingItem(
              icon: Icons.delete_outline_rounded,
              title: 'Delete account',
              subtitle: 'Permanently remove your account and associated data',
              iconColor: AppDesignSystem.error,
              iconBgColor: AppDesignSystem.error.withValues(alpha: 0.09),
              titleColor: AppDesignSystem.error,
              onTap: _isProcessing ? () {} : _handleDeleteAccount,
              trailing: _isProcessing
                  ? const SizedBox(width: 16, height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Icon(Icons.chevron_right_rounded,
                      color: AppDesignSystem.error.withValues(alpha: 0.65), size: 21),
            ),
          ]),
        ],
        const SizedBox(height: 28),
        Center(
          child: Text('MUDAY  ·  ETHIOPIAN STYLE, REIMAGINED',
            textAlign: TextAlign.center,
            style: AppDesignSystem.labelSmall.copyWith(
              color: AppDesignSystem.onSurfaceSecondary.withValues(alpha: 0.72),
              fontSize: 9, letterSpacing: 1.15)),
        ),
        const SizedBox(height: 20),
      ],
    );

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context),
            Expanded(
              child: ListView(
                padding: EdgeInsets.symmetric(
                  horizontal: isDesktop ? 24 : 16,
                  vertical: 12,
                ),
                children: [
                  if (isDesktop)
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 760),
                        child: content,
                      ),
                    )
                  else
                    content,
                  if (isDesktop) const WebFooter(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }


  String _selectedLanguageLabel(BuildContext context, Locale? locale) {
    if (locale == null) {
      return AppLocalization.of(context)!.systemLanguage;
    }
    return locale.languageCode == 'am' ? 'አማርኛ' : 'English';
  }

  Future<void> _showLanguagePicker() async {
    final selectedLocale = ref.read(appLocaleProvider);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                selectedLocale == null
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
              ),
              title: Text(AppLocalization.of(sheetContext)!.systemLanguage),
              onTap: () async {
                await ref.read(appLocaleProvider.notifier).setLocale(null);
                if (sheetContext.mounted) Navigator.of(sheetContext).pop();
              },
            ),
            ListTile(
              leading: Icon(
                selectedLocale?.languageCode == 'en'
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
              ),
              title: const Text('English'),
              onTap: () async {
                await ref.read(appLocaleProvider.notifier)
                    .setLocale(const Locale('en', 'US'));
                if (sheetContext.mounted) Navigator.of(sheetContext).pop();
              },
            ),
            ListTile(
              leading: Icon(
                selectedLocale?.languageCode == 'am'
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
              ),
              title: const Text('አማርኛ'),
              onTap: () async {
                await ref.read(appLocaleProvider.notifier)
                    .setLocale(const Locale('am', 'ET'));
                if (sheetContext.mounted) Navigator.of(sheetContext).pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsIntro() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppDesignSystem.primary.withValues(alpha: 0.16),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppDesignSystem.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(Icons.tune_rounded,
              color: AppDesignSystem.primary, size: 23),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Make MUDAY yours',
                  style: AppDesignSystem.titleMedium.copyWith(
                    color: AppDesignSystem.heading,
                    fontWeight: FontWeight.w800,
                  )),
                const SizedBox(height: 4),
                Text('Manage your account, experience and privacy.',
                  style: AppDesignSystem.bodySmall.copyWith(
                    color: AppDesignSystem.onSurfaceSecondary,
                  )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsGroup(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppDesignSystem.outlineVariant),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(children: children),
      ),
    );
  }

  Widget _buildSettingIcon(IconData icon) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: AppDesignSystem.primary.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(icon, color: AppDesignSystem.primary, size: 20),
    );
  }

  Widget _buildPrivacyCard() {
    return Container(
      margin: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppDesignSystem.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppDesignSystem.primary.withValues(alpha: 0.1)),
            ),
            child: Row(
              children: [
                Icon(Icons.security_outlined, color: AppDesignSystem.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your Privacy Choices',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppDesignSystem.heading,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Control analytics and crash reporting',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppDesignSystem.heading,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: _privacyChoicesEnabled,
                  onChanged:
                      _isSavingPrivacyPreference
                          ? null
                          : _updatePrivacyPreference,
                  activeThumbColor: AppDesignSystem.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(3, 23, 3, 9),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: AppDesignSystem.onSurfaceSecondary,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.15,
          fontSize: 10,
        ),
      ),
    );
  }

  Widget _buildSettingItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Widget? trailing,
    Color? iconColor,
    Color? iconBgColor,
    Color? titleColor,
  }) {
    final effectiveIconColor = iconColor ?? AppDesignSystem.primary;
    final effectiveIconBgColor =
        iconBgColor ?? AppDesignSystem.primary.withValues(alpha: 0.09);
    final effectiveTitleColor = titleColor ?? AppDesignSystem.heading;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: AppDesignSystem.outlineVariant.withValues(alpha: 0.75),
                width: 0.8,
              ),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: effectiveIconBgColor,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: effectiveIconColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppDesignSystem.labelLarge.copyWith(
                      color: effectiveTitleColor,
                      fontWeight: FontWeight.w700,
                    )),
                    const SizedBox(height: 3),
                    Text(subtitle, maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppDesignSystem.bodySmall.copyWith(
                        color: AppDesignSystem.onSurfaceSecondary,
                        height: 1.25,
                      )),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              trailing ?? Icon(Icons.chevron_right_rounded,
                color: AppDesignSystem.onSurfaceSecondary, size: 21),
            ],
          ),
        ),
      ),
    );
  }
}
