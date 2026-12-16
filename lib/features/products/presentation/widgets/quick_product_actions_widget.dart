import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../auth/services/auth_service.dart';
import '../../../../core/design/app_design_system.dart';

/// Quick access widget for product management actions
/// Can be placed on any screen to provide quick access to add/manage products
/// Only visible to sellers and admins
class QuickProductActionsWidget extends ConsumerWidget {
  final bool showAsCard;
  final bool showManageButton;
  final bool horizontal;
  final EdgeInsets? padding;

  const QuickProductActionsWidget({
    super.key,
    this.showAsCard = true,
    this.showManageButton = true,
    this.horizontal = true,
    this.padding,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authServiceProvider);
    final user = authState.user;

    // Only show for sellers and admins
    if (user?.isSeller != true && user?.isAdmin != true) {
      return const SizedBox.shrink();
    }

    final content = _buildContent(context, authState);

    if (showAsCard) {
      return Container(
        width: double.infinity,
        margin: padding ?? const EdgeInsets.all(16),
        child: Card(
          elevation: 0,
          color: AppDesignSystem.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: AppDesignSystem.outlineVariant),
          ),
          child: Padding(padding: const EdgeInsets.all(16), child: content),
        ),
      );
    }

    return Padding(
      padding: padding ?? const EdgeInsets.all(16),
      child: content,
    );
  }

  Widget _buildContent(BuildContext context, authState) {
    final isAdmin = authState.user?.isAdmin == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          isAdmin ? 'Admin Tools' : 'Seller Tools',
          style: AppDesignSystem.titleMedium.copyWith(
            fontWeight: FontWeight.bold,
            color: AppDesignSystem.heading,
          ),
        ),
        const SizedBox(height: 12),
        horizontal
            ? Row(children: _buildButtons(context))
            : Column(children: _buildButtons(context)),
      ],
    );
  }

  List<Widget> _buildButtons(BuildContext context) {
    final buttons = <Widget>[
      Expanded(
        child: ElevatedButton.icon(
          onPressed: () => context.pushNamed('addProduct'),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Add Product'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppDesignSystem.primary,
            foregroundColor: AppDesignSystem.onPrimary,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ),
    ];

    if (showManageButton) {
      if (horizontal) {
        buttons.add(const SizedBox(width: 12));
      } else {
        buttons.add(const SizedBox(height: 12));
      }

      buttons.add(
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => context.pushNamed('manageProducts'),
            icon: const Icon(Icons.inventory_outlined, size: 18),
            label: const Text('Manage'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppDesignSystem.secondary,
              foregroundColor: AppDesignSystem.onSecondary,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
      );
    }

    return buttons;
  }
}

/// Compact version for smaller spaces (e.g., app bars, drawers)
class CompactProductActionsWidget extends ConsumerWidget {
  const CompactProductActionsWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authServiceProvider);
    final user = authState.user;

    // Only show for sellers and admins
    if (user?.isSeller != true && user?.isAdmin != true) {
      return const SizedBox.shrink();
    }

    return PopupMenuButton<String>(
      icon: const Icon(Icons.add_business),
      tooltip: 'Product Actions',
      onSelected: (value) {
        switch (value) {
          case 'add':
            context.pushNamed('addProduct');
            break;
          case 'manage':
            context.pushNamed('manageProducts');
            break;
        }
      },
      itemBuilder:
          (context) => [
            const PopupMenuItem(
              value: 'add',
              child: ListTile(
                leading: Icon(Icons.add, color: AppDesignSystem.primary),
                title: Text('Add Product'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
            const PopupMenuItem(
              value: 'manage',
              child: ListTile(
                leading: Icon(Icons.inventory_outlined, color: AppDesignSystem.secondary),
                title: Text('Manage Products'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ],
    );
  }
}
