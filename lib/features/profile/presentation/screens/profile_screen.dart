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
          Positioned.fill(
            child: ColoredBox(color: AppDesignSystem.background),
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
    final displayName = user?.displayName.trim().isNotEmpty == true
        ? user!.displayName.trim()
        : user?.name.trim().isNotEmpty == true
            ? user!.name.trim()
            : user?.email.split('@').first ?? 'Member';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left Column: Account Navigation (width 300px)
        Container(
          width: 300,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppDesignSystem.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppDesignSystem.heading.withValues(alpha: 0.12),
            ),
            boxShadow: [
              BoxShadow(
                color: AppDesignSystem.border,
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
                            color: AppDesignSystem.onSurfaceSecondary,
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
                  user?.isAdmin == true
                      ? 'ADMIN ACCOUNT'
                      : (user?.isSeller == true
                          ? 'SELLER ACCOUNT'
                          : 'CUSTOMER ACCOUNT'),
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
                  gradient: LinearGradient(
                    colors: [AppDesignSystem.primary, AppDesignSystem.primaryPressed],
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
                            'Review your orders, manage delivery addresses, and update your account details in one place.',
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
                        foregroundColor: AppDesignSystem.onPrimary,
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
                      subtitle: 'View the payment options available to your account',
                      actionLabel: 'Payment Methods',
                      onTap: () => context.push('/payment-methods'),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: _dashboardSummaryTile(
                      icon: Icons.support_agent_outlined,
                      title: 'Customer Support',
                      subtitle: 'Find the available ways to contact MUDAY',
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
            Icon(icon, size: 18, color: color ?? AppDesignSystem.heading),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: color ?? AppDesignSystem.heading,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right,
              size: 16,
              color: color ?? AppDesignSystem.border,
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
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppDesignSystem.heading.withValues(alpha: 0.1),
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
                child: Icon(icon, color: AppDesignSystem.heading, size: 22),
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
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppDesignSystem.heading,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              color: AppDesignSystem.onSurfaceSecondary,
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
          color: AppDesignSystem.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppDesignSystem.heading.withValues(alpha: 0.15),
          ),
          boxShadow: [
            BoxShadow(
              color: AppDesignSystem.border,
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
                child: Icon(
                  Icons.person_outline,
                  size: 44,
                  color: AppDesignSystem.heading,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'SIGN IN TO YOUR ACCOUNT',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
                color: AppDesignSystem.heading,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Access your saved wishlist, view past orders, and manage checkout details.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppDesignSystem.onSurfaceSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 28),
            ElevatedButton(
              onPressed: () => context.push('/login'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppDesignSystem.primary,
                foregroundColor: AppDesignSystem.onPrimary,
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
                foregroundColor: AppDesignSystem.heading,
                side: BorderSide(
                  color: AppDesignSystem.heading.withValues(alpha: 0.4),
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
            centerTitle: false,
            titleSpacing: 20,
            automaticallyImplyLeading: false,
            title: Text(
              authState.isAuthenticated ? 'MY ACCOUNT' : 'WELCOME TO MUDAY',
              style: AppDesignSystem.titleMedium.copyWith(
                color: AppDesignSystem.heading,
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
                          style: TextStyle(color: AppDesignSystem.heading, fontWeight: FontWeight.w900),
                        ),
                        isLabelVisible: unreadCount > 0,
                        child: Icon(
                          Icons.chat_bubble_outline_rounded,
                          color: AppDesignSystem.heading,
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
                          style: TextStyle(color: AppDesignSystem.heading, fontWeight: FontWeight.w900),
                        ),
                        isLabelVisible: unreadCount > 0,
                        child: Icon(
                          Icons.notifications_none_rounded,
                          color: AppDesignSystem.heading,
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
                    color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.92),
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
                          color: AppDesignSystem.heading,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Create an account to save favourite pieces and manage your MUDAY orders.',
                        textAlign: TextAlign.center,
                        style: AppDesignSystem.bodyMedium.copyWith(
                          color: AppDesignSystem.heading.withValues(alpha: 0.7),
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
                            gradient: LinearGradient(
                              colors: [AppDesignSystem.warmGold, AppDesignSystem.primaryVariant],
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
                                color: AppDesignSystem.heading,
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
                              color: AppDesignSystem.heading.withValues(alpha: 0.6),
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
            color: AppDesignSystem.heading,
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
    final user = authState.user;
    final displayName = (user?.displayName.trim().isNotEmpty == true
            ? user!.displayName.trim()
            : user?.name.trim().isNotEmpty == true
                ? user!.name.trim()
                : user?.email.split('@').first ?? 'Member')
        .trim();
    final firstName = displayName.split(RegExp(r'\s+')).first;
    final isPrivileged = user?.isAdmin == true || user?.isSeller == true;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildAccountIdentityCard(
            displayName: displayName,
            email: user?.email ?? '',
            photoUrl: user?.photoUrl ?? '',
            roleLabel: user?.isAdmin == true
                ? 'ADMIN'
                : user?.isSeller == true ? 'SELLER' : 'MUDAY MEMBER',
            onEdit: () => context.push('/my-info'),
          ),
          const SizedBox(height: 22),
          if (authState.hasLimitedAccess) ...[
            _buildLimitedAccessBanner(),
            const SizedBox(height: 22),
          ],
          Text(
            'GOOD TO SEE YOU, \${firstName.toUpperCase()}',
            style: AppDesignSystem.labelSmall.copyWith(
              color: AppDesignSystem.onSurfaceSecondary,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.25,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Your account, all in one place.',
            style: AppDesignSystem.titleMedium.copyWith(
              color: AppDesignSystem.heading,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          _buildAccountShortcutGrid(context),
          const SizedBox(height: 26),
          _buildAccountSectionHeading('SHOPPING & ORDERS'),
          _buildMenuSection([
            _buildMenuItem(context, icon: Icons.receipt_long_outlined,
              title: 'My orders', subtitle: 'View purchases and follow delivery progress',
              onTap: () => context.push('/orders')),
            _buildMenuItem(context, icon: Icons.favorite_border_rounded,
              title: 'Saved pieces', subtitle: 'Your wishlist and favourite finds',
              onTap: () => context.push('/wishlist')),
            _buildMenuItem(context, icon: Icons.location_on_outlined,
              title: 'Delivery addresses', subtitle: 'Manage where your orders should arrive',
              onTap: () {
                if (authState.hasLimitedAccess || authState.pendingRegistrationFee) {
                  _openRegistrationFeeGate();
                  return;
                }
                context.push('/addresses');
              }),
            _buildMenuItem(context, icon: Icons.notifications_active_outlined,
              title: 'Notify me list', subtitle: 'Products you asked us to watch',
              onTap: () => context.push('/notify-me-list')),
            _buildMenuItem(context, icon: Icons.card_giftcard_outlined,
              title: 'MUDAY gift cards', subtitle: 'View and manage your gift cards',
              onTap: () {
                if (authState.hasLimitedAccess || authState.pendingRegistrationFee) {
                  _openRegistrationFeeGate();
                  return;
                }
                context.push('/gift-cards');
              }),
          ]),
          const SizedBox(height: 22),
          _buildAccountSectionHeading('COMMUNICATION'),
          _buildMenuSection([
            _buildMenuItem(context, icon: Icons.chat_bubble_outline_rounded,
              title: 'Messages', subtitle: 'Conversations with sellers and support',
              onTap: () => context.push('/chats'),
              trailing: Consumer(builder: (context, ref, _) {
                final count = ref.watch(chatProvider).unreadCount;
                return count > 0 ? _buildBadgeTrailing(count)
                    : Icon(Icons.chevron_right_rounded,
                        color: AppDesignSystem.onSurfaceSecondary, size: 20);
              })),
            _buildMenuItem(context, icon: Icons.notifications_none_rounded,
              title: 'Notifications', subtitle: 'Order updates and account activity',
              onTap: () => context.push('/notifications'),
              trailing: Consumer(builder: (context, ref, _) {
                final count = ref.watch(notificationProvider).unreadCount;
                return count > 0 ? _buildBadgeTrailing(count)
                    : Icon(Icons.chevron_right_rounded,
                        color: AppDesignSystem.onSurfaceSecondary, size: 20);
              })),
          ]),
          const SizedBox(height: 22),
          _buildAccountSectionHeading('ACCOUNT & PREFERENCES'),
          _buildMenuSection([
            _buildMenuItem(context, icon: Icons.person_outline_rounded,
              title: 'Personal information', subtitle: 'Name, contact details and profile photo',
              onTap: () => context.push('/my-info')),
            _buildMenuItem(context, icon: Icons.public_outlined,
              title: 'Currency & region', subtitle: 'Your location and shopping preferences',
              onTap: () => context.push('/country-region')),
            _buildMenuItem(context, icon: Icons.settings_outlined,
              title: 'Settings', subtitle: 'Appearance, privacy and app preferences',
              onTap: () => context.push('/settings')),
            _buildMenuItem(context, icon: Icons.straighten_rounded,
              title: 'Size guide', subtitle: 'Find the right fit',
              onTap: () => context.push('/size-guide')),
          ]),
          if (isPrivileged) ...[
            const SizedBox(height: 22),
            _buildAccountSectionHeading('YOUR WORKSPACE'),
            _buildMenuSection([
              _buildMenuItem(context,
                icon: user?.isAdmin == true ? Icons.admin_panel_settings_outlined : Icons.storefront_outlined,
                title: user?.isAdmin == true ? 'Admin management' : 'MUDAY Studio',
                subtitle: user?.isAdmin == true
                    ? 'Manage the marketplace' : 'Manage your shop and seller activity',
                badge: user?.isAdmin == true ? 'ADMIN' : 'SELLER',
                onTap: () => context.push('/admin-tools')),
            ]),
          ],
          const SizedBox(height: 22),
          _buildAccountSectionHeading('HELP & INFORMATION'),
          _buildMenuSection([
            _buildMenuItem(context, icon: Icons.support_agent_outlined,
              title: 'Help center', subtitle: 'Get help with shopping and your account',
              onTap: () => context.push('/help-center')),
            _buildMenuItem(context, icon: Icons.privacy_tip_outlined,
              title: 'Privacy policy',
              onTap: () => _openLegalDocument(context, 'assets/legal/privacy_policy.md', 'Privacy Policy')),
            _buildMenuItem(context, icon: Icons.info_outline_rounded,
              title: 'About MUDAY',
              onTap: () => _openLegalDocument(context, 'assets/legal/about.md', 'About MUDAY')),
            _buildMenuItem(context, icon: Icons.description_outlined,
              title: 'Terms of service',
              onTap: () => _openLegalDocument(context, 'assets/legal/terms_of_service.md', 'Terms of Service')),
          ]),
          const SizedBox(height: 26),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton.icon(
              onPressed: () => _showSignOutDialog(context, ref),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppDesignSystem.error,
                side: BorderSide(color: AppDesignSystem.error.withValues(alpha: 0.38)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: Text('Sign out', style: AppDesignSystem.labelLarge.copyWith(
                color: AppDesignSystem.error, fontWeight: FontWeight.w800)),
            ),
          ),
          const SizedBox(height: 18),
          Center(child: Text('MUDAY  ·  ETHIOPIAN STYLE, REIMAGINED',
            textAlign: TextAlign.center,
            style: AppDesignSystem.labelSmall.copyWith(
              color: AppDesignSystem.onSurfaceSecondary.withValues(alpha: 0.75),
              fontSize: 9, letterSpacing: 1.1))),
        ],
      ),
    );
  }

  Widget _buildAccountIdentityCard({
    required String displayName,
    required String email,
    required String photoUrl,
    required String roleLabel,
    required VoidCallback onEdit,
  }) {
    final hasPhoto = photoUrl.trim().isNotEmpty;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppDesignSystem.primary.withValues(alpha: 0.22)),
        boxShadow: [BoxShadow(
          color: AppDesignSystem.shadow.withValues(alpha: 0.35),
          blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(shape: BoxShape.circle,
              border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.75), width: 1.5)),
            child: CircleAvatar(
              radius: 31,
              backgroundColor: AppDesignSystem.surfaceVariant,
              backgroundImage: hasPhoto
                  ? NetworkImage(normalizeImageUrlForDisplay(photoUrl)) : null,
              child: hasPhoto ? null : Text(
                displayName.isNotEmpty ? displayName.characters.first.toUpperCase() : 'M',
                style: TextStyle(color: AppDesignSystem.primary, fontSize: 25, fontWeight: FontWeight.w800)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(displayName, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: AppDesignSystem.titleMedium.copyWith(
                  color: AppDesignSystem.heading, fontWeight: FontWeight.w800)),
              if (email.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(email, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: AppDesignSystem.bodySmall.copyWith(color: AppDesignSystem.onSurfaceSecondary)),
              ],
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AppDesignSystem.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(30)),
                child: Text(roleLabel, style: AppDesignSystem.labelSmall.copyWith(
                  color: AppDesignSystem.primary, fontWeight: FontWeight.w800,
                  letterSpacing: 0.7, fontSize: 9)),
              ),
            ],
          )),
          const SizedBox(width: 8),
          Material(
            color: AppDesignSystem.surfaceVariant.withValues(alpha: 0.8),
            shape: const CircleBorder(),
            child: IconButton(
              tooltip: 'Edit profile', onPressed: onEdit,
              icon: Icon(Icons.edit_outlined, size: 19, color: AppDesignSystem.heading)),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountShortcutGrid(BuildContext context) {
    final shortcuts = <({IconData icon, String title, String hint, VoidCallback onTap})>[
      (icon: Icons.receipt_long_outlined, title: 'My orders',
        hint: 'Purchases & delivery', onTap: () => context.push('/orders')),
      (icon: Icons.favorite_border_rounded, title: 'Wishlist',
        hint: 'Saved pieces', onTap: () => context.push('/wishlist')),
      (icon: Icons.chat_bubble_outline_rounded, title: 'Messages',
        hint: 'Seller conversations', onTap: () => context.push('/chats')),
      (icon: Icons.notifications_none_rounded, title: 'Updates',
        hint: 'Notifications', onTap: () => context.push('/notifications')),
    ];
    return GridView.count(
      crossAxisCount: 2, shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 2.35,
      children: shortcuts.map((shortcut) => Material(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(17),
        child: InkWell(
          onTap: shortcut.onTap, borderRadius: BorderRadius.circular(17),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: AppDesignSystem.outlineVariant.withValues(alpha: 0.9))),
            child: Row(children: [
              Container(
                width: 37, height: 37,
                decoration: BoxDecoration(
                  color: AppDesignSystem.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12)),
                child: Icon(shortcut.icon, color: AppDesignSystem.primary, size: 19)),
              const SizedBox(width: 10),
              Expanded(child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(shortcut.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: AppDesignSystem.labelMedium.copyWith(
                      color: AppDesignSystem.heading, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(shortcut.hint, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: AppDesignSystem.labelSmall.copyWith(
                      color: AppDesignSystem.onSurfaceSecondary, fontSize: 10)),
                ],
              )),
            ]),
          ),
        ),
      )).toList(),
    );
  }

  Widget _buildAccountSectionHeading(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 10),
      child: Text(title, style: AppDesignSystem.labelSmall.copyWith(
        color: AppDesignSystem.onSurfaceSecondary,
        fontWeight: FontWeight.w800, letterSpacing: 1.15)),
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
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppDesignSystem.border,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppDesignSystem.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppDesignSystem.primary,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.lock_outline, color: AppDesignSystem.onPrimary, size: 18),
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
                    color: AppDesignSystem.heading,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Purchase-related profile actions are locked until you complete payment.',
                  style: AppDesignSystem.bodySmall.copyWith(
                    color: AppDesignSystem.heading.withValues(alpha: 0.75),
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
        child: Icon(icon, color: AppDesignSystem.warmGold, size: 20),
      ),
    );
  }

  Widget _buildMenuSection(List<Widget> items) {
    return Container(
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppDesignSystem.outlineVariant),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(
          children: [
            for (var index = 0; index < items.length; index++) ...[
              items[index],
              if (index != items.length - 1)
                Divider(
                  height: 1,
                  thickness: 1,
                  indent: 57,
                  endIndent: 14,
                  color: AppDesignSystem.outlineVariant.withValues(alpha: 0.75),
                ),
            ],
          ],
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
            style: TextStyle(color: AppDesignSystem.heading, fontSize: 10, fontWeight: FontWeight.w900),
          ),
        ),
        const SizedBox(width: 8),
        Icon(Icons.chevron_right_rounded, color: AppDesignSystem.heading, size: 20),
      ],
    );
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    String? badge,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 15),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppDesignSystem.primary.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppDesignSystem.primary, size: 19),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppDesignSystem.labelMedium.copyWith(
                        color: AppDesignSystem.heading,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppDesignSystem.labelSmall.copyWith(
                          color: AppDesignSystem.onSurfaceSecondary,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                    if (badge != null) ...[
                      const SizedBox(height: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppDesignSystem.primary.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          badge,
                          style: AppDesignSystem.labelSmall.copyWith(
                            color: AppDesignSystem.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 9,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              trailing ?? Icon(
                Icons.chevron_right_rounded,
                color: AppDesignSystem.onSurfaceSecondary,
                size: 20,
              ),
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
            style: AppDesignSystem.bodyMedium.copyWith(color: AppDesignSystem.heading, fontWeight: FontWeight.w600),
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
