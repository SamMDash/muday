import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/chat/presentation/providers/chat_provider.dart';
import 'package:zemen/features/notifications/presentation/providers/notification_provider.dart';
import 'package:zemen/features/auth/presentation/widgets/registration_fee_modal_sheet.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import 'package:zemen/shared/presentation/screens/legal_document_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  Future<void> _openRegistrationFeeGate() async {
    if (!mounted) return;
    await showRegistrationFeeModalSheet(context);
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authServiceProvider);
    final isDesktop = WebLayout.isDesktopWeb(context);

    if (isDesktop) {
      return Scaffold(
        backgroundColor: AppDesignSystem.background,
        body: _buildDesktopProfile(context, ref, authState),
      );
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Background Pattern Layer
          Positioned.fill(
            child: Image.asset(
              'assets/images/ethiopian_pattern_bg.jpg',
              fit: BoxFit.cover,
            ),
          ),

          // Gradient Veil for readability
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppDesignSystem.warmCream.withValues(alpha: 0.85),
                    AppDesignSystem.warmCream.withValues(alpha: 0.95),
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                _buildAppBar(authState),
                Expanded(
                  child: authState.isAuthenticated
                      ? _buildAuthenticatedProfile(context, ref, authState)
                      : _buildUnauthenticatedProfile(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopProfile(
    BuildContext context,
    WidgetRef ref,
    AuthState authState,
  ) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: WebLayout.contentMaxWidth,
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
                child: authState.isAuthenticated
                    ? _buildDesktopAuthenticatedDashboard(
                        context,
                        ref,
                        authState,
                      )
                    : _buildDesktopUnauthenticatedCard(context),
              ),
            ),
          ),
          const SizedBox(height: 48),
          const WebFooter(),
        ],
      ),
    );
  }

  Widget _buildDesktopAuthenticatedDashboard(
    BuildContext context,
    WidgetRef ref,
    AuthState authState,
  ) {
    final user = authState.user;
    final displayName = user?.email.split('@').first ?? 'Member';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left Column: Account Navigation (width 300px)
        Container(
          width: 300,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppDesignSystem.warmBrown.withValues(alpha: 0.12),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppDesignSystem.primary,
                    child: Text(
                      displayName.substring(0, 1).toUpperCase(),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.email ?? '',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[600],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  user?.isSeller == true
                      ? '⭐ VERIFIED SELLER'
                      : (user?.isAdmin == true
                          ? '👑 ADMIN'
                          : '✨ PREMIER MEMBER'),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Divider(),
              const SizedBox(height: 10),
              _desktopAccountNavItem(
                icon: Icons.person_outline,
                title: 'My Profile Information',
                onTap: () => context.push('/my-info'),
              ),
              _desktopAccountNavItem(
                icon: Icons.receipt_long_outlined,
                title: 'My Orders',
                onTap: () => context.push('/orders'),
              ),
              _desktopAccountNavItem(
                icon: Icons.location_on_outlined,
                title: 'Saved Addresses',
                onTap: () => context.push('/saved-addresses'),
              ),
              _desktopAccountNavItem(
                icon: Icons.payment_outlined,
                title: 'Payment Methods',
                onTap: () => context.push('/payment-methods'),
              ),
              _desktopAccountNavItem(
                icon: Icons.straighten_outlined,
                title: 'Size Guide',
                onTap: () => context.push('/size-guide'),
              ),
              _desktopAccountNavItem(
                icon: Icons.card_giftcard_outlined,
                title: 'Gift Cards',
                onTap: () => context.push('/gift-cards'),
              ),
              _desktopAccountNavItem(
                icon: Icons.settings_outlined,
                title: 'Account Settings',
                onTap: () => context.push('/settings'),
              ),
              if (user?.isAdmin == true)
                _desktopAccountNavItem(
                  icon: Icons.admin_panel_settings_outlined,
                  title: 'Admin Tools',
                  onTap: () => context.push('/admin-tools'),
                ),
              const SizedBox(height: 10),
              const Divider(),
              const SizedBox(height: 10),
              _desktopAccountNavItem(
                icon: Icons.logout,
                title: 'Sign Out',
                color: Colors.redAccent,
                onTap: () async {
                  await ref.read(authServiceProvider.notifier).logout();
                },
              ),
            ],
          ),
        ),

        const SizedBox(width: 32),

        // Right Column: Dashboard cards
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Welcome Card
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppDesignSystem.warmBrown, Color(0xFF2C1810)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'WELCOME BACK, ${displayName.toUpperCase()}!',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Manage your Ethiopian fashion orders, delivery addresses, and personal style settings in one place.',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    ElevatedButton(
                      onPressed: () => context.push('/orders'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppDesignSystem.warmGold,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'VIEW ORDERS',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Overview Grid
              Row(
                children: [
                  Expanded(
                    child: _dashboardSummaryTile(
                      icon: Icons.shopping_bag_outlined,
                      title: 'My Orders',
                      subtitle: 'Track current shipments & order history',
                      actionLabel: 'View Orders',
                      onTap: () => context.push('/orders'),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: _dashboardSummaryTile(
                      icon: Icons.pin_drop_outlined,
                      title: 'Delivery Addresses',
                      subtitle:
                          'Manage home & business shipping destinations',
                      actionLabel: 'Manage Addresses',
                      onTap: () => context.push('/saved-addresses'),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    child: _dashboardSummaryTile(
                      icon: Icons.credit_card_outlined,
                      title: 'Payment & Wallet',
                      subtitle: 'Telebirr, CBE Birr & saved cards',
                      actionLabel: 'Payment Methods',
                      onTap: () => context.push('/payment-methods'),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: _dashboardSummaryTile(
                      icon: Icons.support_agent_outlined,
                      title: 'Customer Support',
                      subtitle: 'Get help with orders, sizing & returns',
                      actionLabel: 'Visit Help Center',
                      onTap: () => context.push('/help-center'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _desktopAccountNavItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? color,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color ?? Colors.black87),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: color ?? Colors.black87,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right,
              size: 16,
              color: color ?? Colors.grey[400],
            ),
          ],
        ),
      ),
    );
  }

  Widget _dashboardSummaryTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required String actionLabel,
    required VoidCallback onTap,
  }) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppDesignSystem.warmBrown.withValues(alpha: 0.1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppDesignSystem.warmGold.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppDesignSystem.warmBrown, size: 22),
              ),
              const Spacer(),
              TextButton(
                onPressed: onTap,
                style: TextButton.styleFrom(
                  foregroundColor: AppDesignSystem.primary,
                  padding: EdgeInsets.zero,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      actionLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Icon(Icons.chevron_right, size: 16),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopUnauthenticatedCard(BuildContext context) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppDesignSystem.warmBrown.withValues(alpha: 0.15),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                ),
                child: const Icon(
                  Icons.person_outline,
                  size: 44,
                  color: AppDesignSystem.warmBrown,
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'SIGN IN TO YOUR ACCOUNT',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Access your saved wishlist, view past orders, and manage checkout details.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey[600],
                height: 1.4,
              ),
            ),
            const SizedBox(height: 28),
            ElevatedButton(
              onPressed: () => context.push('/login'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppDesignSystem.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'SIGN IN',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => context.push('/register'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppDesignSystem.warmBrown,
                side: BorderSide(
                  color: AppDesignSystem.warmBrown.withValues(alpha: 0.4),
                ),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'CREATE ACCOUNT',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(AuthState authState) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.transparent,
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
            automaticallyImplyLeading: false,
            title: Text(
              authState.isAuthenticated ? 'MUDAY' : 'JOIN MUDAY',
              style: AppDesignSystem.titleMedium.copyWith(
                color: AppDesignSystem.warmBrown,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
            actions: [
              if (authState.isAuthenticated) ...[
                IconButton(
                  onPressed: () => context.push('/chats'),
                  icon: Consumer(
                    builder: (context, ref, _) {
                      final unreadCount = ref.watch(chatProvider).unreadCount;
                      return Badge(
                        backgroundColor: AppDesignSystem.warmGold,
                        label: Text(
                          unreadCount > 99 ? '99+' : '$unreadCount',
                          style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900),
                        ),
                        isLabelVisible: unreadCount > 0,
                        child: const Icon(
                          Icons.chat_bubble_outline_rounded,
                          color: AppDesignSystem.warmBrown,
                        ),
                      );
                    },
                  ),
                ),
                IconButton(
                  onPressed: () => context.push('/notifications'),
                  icon: Consumer(
                    builder: (context, ref, _) {
                      final unreadCount = ref.watch(notificationProvider).unreadCount;
                      return Badge(
                        backgroundColor: AppDesignSystem.warmGold,
                        label: Text(
                          unreadCount > 99 ? '99+' : '$unreadCount',
                          style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900),
                        ),
                        isLabelVisible: unreadCount > 0,
                        child: const Icon(
                          Icons.notifications_none_rounded,
                          color: AppDesignSystem.warmBrown,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUnauthenticatedProfile(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 40),

            // Glassmorphic Welcome Card
            ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: AppDesignSystem.ethiopianGradient,
                          boxShadow: [
                            BoxShadow(
                              color: AppDesignSystem.warmGold.withValues(alpha: 0.3),
                              blurRadius: 15,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.person_pin_rounded, size: 40, color: Colors.white),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'THE MAGIC AWAITS',
                        textAlign: TextAlign.center,
                        style: AppDesignSystem.titleLarge.copyWith(
                          fontWeight: FontWeight.w900,
                          color: AppDesignSystem.warmBrown,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Join Ethiopia\'s premier cultural marketplace to curate your legacy collection.',
                        textAlign: TextAlign.center,
                        style: AppDesignSystem.bodyMedium.copyWith(
                          color: AppDesignSystem.warmBrown.withValues(alpha: 0.7),
                          height: 1.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 32),
                      
                      // Sign In Button
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppDesignSystem.warmGold, Color(0xFFE5C158)],
                            ),
                            borderRadius: BorderRadius.circular(28),
                            boxShadow: [
                              BoxShadow(
                                color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            onPressed: () => context.push('/login'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                            ),
                            child: Text(
                              'SIGN IN TO MUDAY',
                              style: AppDesignSystem.labelLarge.copyWith(
                                fontWeight: FontWeight.w900,
                                color: Colors.black87,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      // Register Link
                      TextButton(
                        onPressed: () => context.push('/register'),
                        child: RichText(
                          text: TextSpan(
                            text: 'New to our collective? ',
                            style: AppDesignSystem.labelMedium.copyWith(
                              color: AppDesignSystem.warmBrown.withValues(alpha: 0.6),
                              fontWeight: FontWeight.w600,
                            ),
                            children: [
                              TextSpan(
                                text: 'JOIN NOW',
                                style: TextStyle(
                                  color: AppDesignSystem.warmGold,
                                  fontWeight: FontWeight.w900,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 48),
            _buildBenefitsSection(context),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildBenefitsSection(BuildContext context) {
    final benefits = [
      ('save', 'Save Favorites', 'Keep your favorite items handy'),
      ('contact', 'Contact Sellers', 'Arrange payment and delivery directly'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Benefits of joining',
          style: AppDesignSystem.titleMedium.copyWith(
            fontWeight: FontWeight.w800,
            color: AppDesignSystem.warmBrown,
          ),
        ),
        const SizedBox(height: 16),
        ...benefits.map(
          (benefit) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
                  ),
                  child: Icon(
                    benefit.$1 == 'save'
                        ? Icons.favorite_border
                      : Icons.chat_bubble_outline,
                    color: AppDesignSystem.warmGold,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        benefit.$2,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppDesignSystem.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        benefit.$3,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppDesignSystem.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // COMMENTED OUT: Only default currency (ETB) is displayed to users
  // Widget _buildCurrencySection() {
  //   final currency = ref.watch(currencyProvider);
  //
  //   return Column(
  //     crossAxisAlignment: CrossAxisAlignment.start,
  //     children: [
  //       const Divider(color: AppDesignSystem.outline),
  //       const SizedBox(height: 16),
  //       Text(
  //         'Shopping Preferences',
  //         style: Theme.of(context).textTheme.titleSmall?.copyWith(
  //               fontWeight: FontWeight.w600,
  //               color: AppDesignSystem.primary,
  //             ),
  //       ),
  //       const SizedBox(height: 12),
  //       Container(
  //         padding: const EdgeInsets.all(12),
  //         decoration: BoxDecoration(
  //           border: Border.all(color: AppDesignSystem.outline),
  //           borderRadius: BorderRadius.circular(8),
  //         ),
  //         child: Row(
  //           mainAxisAlignment: MainAxisAlignment.spaceBetween,
  //           children: [
  //             Text(
  //               'Currency: ${currency.symbol}',
  //               style: Theme.of(context).textTheme.bodyMedium?.copyWith(
  //                     color: AppDesignSystem.onSurface,
  //                   ),
  //             ),
  //             Icon(
  //               Icons.chevron_right,
  //               color: AppDesignSystem.onSurfaceVariant,
  //               size: 20,
  //             ),
  //           ],
  //         ),
  //       ),
  //     ],
  //   );
  // }

  Widget _buildAuthenticatedProfile(
    BuildContext context,
    WidgetRef ref,
    AuthState authState,
  ) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        children: [
          // Glassmorphic User Header
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppDesignSystem.warmGold.withValues(alpha: 0.15),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: (authState.user?.photoUrl ?? '').isEmpty
                                ? AppDesignSystem.ethiopianGradient
                                : null,
                            boxShadow: [
                              BoxShadow(
                                color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                            image: (authState.user?.photoUrl ?? '').isNotEmpty
                                ? DecorationImage(
                                    image: NetworkImage(
                                      normalizeImageUrlForDisplay(authState.user!.photoUrl!),
                                    ),
                                    fit: BoxFit.cover,
                                  )
                                : null,
                          ),
                          child: (authState.user?.photoUrl ?? '').isEmpty
                              ? Center(
                                  child: Text(
                                    authState.user != null && authState.user!.name.isNotEmpty
                                        ? authState.user!.name[0].toUpperCase()
                                        : 'U',
                                    style: const TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                authState.user?.name.toUpperCase() ?? "USER",
                                style: AppDesignSystem.titleMedium.copyWith(
                                  fontWeight: FontWeight.w900,
                                  color: AppDesignSystem.warmBrown,
                                  letterSpacing: 1.0,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                authState.user?.email ?? 'No email provided',
                                style: AppDesignSystem.labelSmall.copyWith(
                                  color: AppDesignSystem.warmBrown.withValues(alpha: 0.6),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Edit profile circular button
                        _buildCircleActionButton(
                          icon: Icons.edit_note_rounded,
                          onTap: () => context.push('/my-info'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),

          if (authState.hasLimitedAccess) ...[
            _buildLimitedAccessBanner(),
            const SizedBox(height: 16),
          ],

          // Menu Items in specialized glass cards
          _buildMenuSection([
            _buildMenuItem(
              context,
              icon: Icons.location_on_outlined,
              title: 'Saved Addresses',
              onTap: () {
                if (authState.hasLimitedAccess || authState.pendingRegistrationFee) {
                  _openRegistrationFeeGate();
                  return;
                }
                context.push('/addresses');
              },
            ),
          ]),

          const SizedBox(height: 16),

          _buildMenuSection([
            _buildMenuItem(
              context,
              icon: Icons.star_outline_rounded,
              title: 'Notify Me List',
              onTap: () => context.push('/notify-me-list'),
            ),
            _buildMenuItem(
              context,
              icon: Icons.card_giftcard_outlined,
              title: 'MUDAY Gift Cards',
              onTap: () {
                if (authState.hasLimitedAccess || authState.pendingRegistrationFee) {
                  _openRegistrationFeeGate();
                  return;
                }
                context.push('/gift-cards');
              },
            ),
            _buildMenuItem(
              context,
              icon: Icons.chat_bubble_outline_rounded,
              title: 'Messages',
              onTap: () => context.push('/chats'),
              trailing: Consumer(
                builder: (context, ref, _) {
                  final unreadCount = ref.watch(chatProvider).unreadCount;
                  if (unreadCount == 0) return const Icon(Icons.chevron_right_rounded, color: AppDesignSystem.warmBrown, size: 20);
                  return _buildBadgeTrailing(unreadCount);
                },
              ),
            ),
          ]),

          const SizedBox(height: 16),

          _buildMenuSection([
            _buildMenuItem(
              context,
              icon: Icons.public_outlined,
              title: 'Currency & Region',
              onTap: () => context.push('/country-region'),
            ),
            _buildMenuItem(
              context,
              icon: Icons.settings_outlined,
              title: 'Settings',
              onTap: () => context.push('/settings'),
            ),
            _buildMenuItem(
              context,
              icon: Icons.help_center_outlined,
              title: 'Cultural Help Center',
              onTap: () => context.push('/help-center'),
            ),
            if (authState.user?.isSeller == true || authState.user?.isAdmin == true)
              _buildMenuItem(
                context,
                icon: authState.user?.isAdmin == true ? Icons.admin_panel_settings_outlined : Icons.store_outlined,
                title: authState.user?.isAdmin == true ? 'Admin Management' : 'MUDAY Studio',
                onTap: () => context.push('/admin-tools'),
                badge: 'ADMIN ONLY',
              ),
          ]),

          const SizedBox(height: 16),

          _buildMenuSection([
            _buildMenuItem(
              context,
              icon: Icons.straighten_rounded,
              title: 'Size Guide',
              onTap: () => context.push('/size-guide'),
            ),
            _buildMenuItem(
              context,
              icon: Icons.privacy_tip_outlined,
              title: 'Privacy Policy',
              onTap: () => _openLegalDocument(
                context,
                'assets/legal/privacy_policy.md',
                'Privacy Policy',
              ),
            ),
            _buildMenuItem(
              context,
              icon: Icons.info_outline_rounded,
              title: 'About MUDAY',
              onTap: () => _openLegalDocument(
                context,
                'assets/legal/about.md',
                'About MUDAY',
              ),
            ),
            _buildMenuItem(
              context,
              icon: Icons.description_outlined,
              title: 'Terms of Service',
              onTap: () => _openLegalDocument(
                context,
                'assets/legal/terms_of_service.md',
                'Terms of Service',
              ),
            ),
          ]),

          const SizedBox(height: 32),

          // Sign Out Button
          SizedBox(
            width: double.infinity,
            height: 56,
            child: OutlinedButton.icon(
              onPressed: () => _showSignOutDialog(context, ref),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppDesignSystem.error,
                side: BorderSide(
                  color: AppDesignSystem.error.withValues(alpha: 0.5),
                  width: 1.5,
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
              ),
              icon: const Icon(Icons.logout_rounded, color: AppDesignSystem.error, size: 20),
              label: Text(
                'SIGN OUT OF MUDAY',
                style: AppDesignSystem.labelLarge.copyWith(
                  fontWeight: FontWeight.w900,
                  color: AppDesignSystem.error,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ),

          const SizedBox(height: 48),
        ],
      ),
    );
  }

  void _openLegalDocument(
    BuildContext context,
    String assetPath,
    String title,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LegalDocumentScreen(
          assetPath: assetPath,
          title: title,
        ),
      ),
    );
  }

  Widget _buildLimitedAccessBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.85),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.lock_outline, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Limited access active',
                  style: AppDesignSystem.labelLarge.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppDesignSystem.warmBrown,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Purchase-related profile actions are locked until you complete payment.',
                  style: AppDesignSystem.bodySmall.copyWith(
                    color: AppDesignSystem.warmBrown.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCircleActionButton({required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.edit_note_rounded, color: AppDesignSystem.warmGold, size: 20),
      ),
    );
  }

  Widget _buildMenuSection(List<Widget> items) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.1)),
          ),
          child: Column(children: items),
        ),
      ),
    );
  }

  Widget _buildBadgeTrailing(int count) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: AppDesignSystem.warmGold,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            count > 99 ? '99+' : '$count',
            style: const TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.w900),
          ),
        ),
        const SizedBox(width: 8),
        const Icon(Icons.chevron_right_rounded, color: AppDesignSystem.warmBrown, size: 20),
      ],
    );
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    Widget? trailing,
    String? badge,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppDesignSystem.warmGold.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppDesignSystem.warmGold, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppDesignSystem.labelMedium.copyWith(
                        color: AppDesignSystem.warmBrown,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (badge != null) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppDesignSystem.warmGold.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          badge,
                          style: AppDesignSystem.labelSmall.copyWith(
                            color: AppDesignSystem.warmGold,
                            fontWeight: FontWeight.w900,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              trailing ?? const Icon(Icons.chevron_right_rounded, color: AppDesignSystem.warmBrown, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  void _showSignOutDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: AppDesignSystem.warmCream,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text(
            'MUDAY LOGOUT',
            style: AppDesignSystem.titleSmall.copyWith(fontWeight: FontWeight.w900, letterSpacing: 1.0),
          ),
          content: Text(
            'Are you sure you want to pause your cultural journey?',
            style: AppDesignSystem.bodyMedium.copyWith(color: AppDesignSystem.warmBrown, fontWeight: FontWeight.w600),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'KEEP CURATING',
                style: AppDesignSystem.labelSmall.copyWith(color: AppDesignSystem.warmGold, fontWeight: FontWeight.w900),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                ref.read(authServiceProvider.notifier).logout();
              },
              child: Text(
                'LOGOUT',
                style: AppDesignSystem.labelSmall.copyWith(color: AppDesignSystem.error, fontWeight: FontWeight.w900),
              ),
            ),
          ],
        );
      },
    );
  }
}
