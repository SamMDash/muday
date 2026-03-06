import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart'; // Added Go Router
import '../../../profile/data/models/user.dart';
import '../../../auth/services/auth_service.dart'; // Updated import
import '../../../auth/presentation/widgets/auth_gate.dart';
import 'package:logger/logger.dart';
import 'professional_analytics_dashboard.dart';
import 'package:zemen/shared/providers/navigation_providers.dart';
import 'package:zemen/core/services/data_preloader.dart';

final logger = Logger();

/// Admin dashboard screen for user management
class AdminUserManagement extends ConsumerStatefulWidget {
  const AdminUserManagement({super.key});

  @override
  ConsumerState<AdminUserManagement> createState() =>
      _AdminUserManagementState();
}

class _AdminUserManagementState extends ConsumerState<AdminUserManagement> {
  bool _isLoading = false;
  String? _error;
  List<User> _users = [];
  @override
  void initState() {
    super.initState();
    // Add a small delay to ensure auth state is properly loaded
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadUsers();
    });
  }

  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final authService = ref.read(authServiceProvider.notifier);

      // Ensure we wait for authentication to be properly loaded
      final authState = ref.read(authServiceProvider);
      if (authState.isLoading) {
        await Future.delayed(const Duration(milliseconds: 200));
      }

      final users = await authService.getAllUsers();

      if (mounted) {
        setState(() {
          _users = users;
          _isLoading = false;
        });
      }
    } catch (e) {
      logger.e('Error loading users: $e');
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authServiceProvider);
    final theme = Theme.of(context);

    // If still loading authentication, show loading screen
    if (authState.isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Admin Dashboard')),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Loading user data...'),
            ],
          ),
        ),
      );
    }

    // Check if user is admin, redirect to auth gate if not
    if (authState.user == null || !authState.user!.isAdmin) {
      return const AuthGate(
        message: 'Admin access required to view this page',
        child: SizedBox(), // Placeholder, won't be shown
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadUsers,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Column(
        children: [
          _buildDashboardMenu(theme),
          Expanded(child: _buildBody(theme)),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // This would typically navigate to a user creation screen
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('User creation to be implemented')),
          );
        },
        tooltip: 'Add User',
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildDashboardMenu(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 5,
            spreadRadius: 1,
          ),
        ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            _buildDashboardMenuItem(
              theme,
              icon: Icons.people,
              label: 'Users',
              isActive: true,
              onTap: () {
                // Already on users page
              },
            ),
            _buildDashboardMenuItem(
              theme,
              icon: Icons.inventory,
              label: 'Products',
              isActive: false,
              onTap: () {
                context.pushNamed('manageProducts');
              },
            ),
            _buildDashboardMenuItem(
              theme,
              icon: Icons.add_box,
              label: 'Add Product',
              isActive: false,
              onTap: () {
                context.pushNamed('addProduct');
              },
            ),
            _buildDashboardMenuItem(
              theme,
              icon: Icons.shopping_bag,
              label: 'Orders',
              isActive: false,
              onTap: () {
                context.go('/orders');
              },
            ),
            _buildDashboardMenuItem(
              theme,
              icon: Icons.category,
              label: 'Categories',
              isActive: false,
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Categories management coming soon'),
                  ),
                );
              },
            ),
            _buildDashboardMenuItem(
              theme,
              icon: Icons.analytics,
              label: 'Analytics',
              isActive: false,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder:
                        (context) => const ProfessionalAnalyticsDashboard(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardMenuItem(
    ThemeData theme, {
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color:
                isActive
                    ? theme.colorScheme.primary.withValues(alpha: 0.1)
                    : null,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color:
                  isActive
                      ? theme.colorScheme.primary
                      : theme.colorScheme.outline.withValues(alpha: 0.5),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color:
                    isActive
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color:
                      isActive
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurface,
                  fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(ThemeData theme) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text('Error: $_error', style: TextStyle(color: Colors.red)),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _loadUsers, child: const Text('Retry')),
          ],
        ),
      );
    }

    if (_users.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.people_outline, size: 48, color: Colors.grey),
            const SizedBox(height: 16),
            const Text('No users found', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: _users.length,
      padding: const EdgeInsets.all(16),
      itemBuilder: (context, index) {
        final user = _users[index];
        return _buildUserCard(user, theme);
      },
    );
  }

  Widget _buildUserCard(User user, ThemeData theme) {
    // Determine if this is the current logged in user
    final currentUser = ref.read(authServiceProvider).user;
    final isCurrentUser = currentUser?.id == user.id;

    Color roleColor;
    switch (user.role) {
      case 'admin':
        roleColor = Colors.red;
        break;
      case 'seller':
        roleColor = Colors.green;
        break;
      case 'buyer':
      default:
        roleColor = Colors.blue;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: theme.colorScheme.primary.withValues(
                    alpha: 0.2 * 255,
                  ),
                  child: Text(
                    user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        user.email,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: roleColor.withValues(alpha: 0.1 * 255),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: roleColor, width: 1),
                  ),
                  child: Text(
                    user.role.toUpperCase(),
                    style: TextStyle(
                      color: roleColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // Edit role button
                OutlinedButton.icon(
                  icon: const Icon(Icons.edit, size: 16),
                  label: const Text('Change Role'),
                  onPressed:
                      isCurrentUser
                          ? null // Disable for current user
                          : () => _showRoleChangeDialog(user),
                ),
                const SizedBox(width: 8),
                // Delete button
                OutlinedButton.icon(
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: const Text('Delete'),
                  onPressed:
                      isCurrentUser
                          ? null // Disable for current user
                          : () => _showDeleteConfirmation(user),
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showRoleChangeDialog(User user) {
    final roles = ['buyer', 'seller', 'admin'];
    String selectedRole = user.role;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text('Change Role for ${user.name}'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children:
                    roles
                        .map(
                          (role) => InkWell(
                            onTap: () {
                              setState(() {
                                selectedRole = role;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color:
                                    selectedRole == role
                                        ? Theme.of(context).colorScheme.primary
                                            .withValues(alpha: 0.1)
                                        : null,
                                border: Border.all(
                                  color:
                                      selectedRole == role
                                          ? Theme.of(
                                            context,
                                          ).colorScheme.primary
                                          : Colors.grey.shade300,
                                  width: 2,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    selectedRole == role
                                        ? Icons.radio_button_checked
                                        : Icons.radio_button_unchecked,
                                    color:
                                        selectedRole == role
                                            ? Theme.of(
                                              context,
                                            ).colorScheme.primary
                                            : Colors.grey,
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    role.toUpperCase(),
                                    style: TextStyle(
                                      fontWeight:
                                          selectedRole == role
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                      color:
                                          selectedRole == role
                                              ? Theme.of(
                                                context,
                                              ).colorScheme.primary
                                              : null,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                        .toList(),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('CANCEL'),
                ),
                TextButton(
                  onPressed: () async {
                    Navigator.of(context).pop();
                    await _updateUserRole(user.id, selectedRole);
                  },
                  child: const Text('SAVE'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showDeleteConfirmation(User user) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Confirm Deletion'),
          content: Text('Are you sure you want to delete ${user.name}?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('CANCEL'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _deleteUser(user.id);
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('DELETE'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _updateUserRole(String userId, String role) async {
    logger.i('Updating user role - userId: $userId, role: $role');

    setState(() {
      _isLoading = true;
    });

    try {
      final authService = ref.read(authServiceProvider.notifier);
      await authService.updateUserRole(userId, role);

      // Refresh the user list
      await _loadUsers();

      // Invalidate the sellers cache and providers when a user's seller status changes
      // This ensures both Shop by Brand section (topSellersProvider) 
      // and All Sellers screen (allSellersProvider) refresh immediately
      await DataPreloader.clearTopSellersCache();
      await DataPreloader.clearAllSellersCache();
      ref.invalidate(topSellersProvider);
      ref.invalidate(allSellersProvider);

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Role updated successfully')));
      }
    } catch (e) {
      logger.e('Error updating role: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error updating role: $e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _deleteUser(String userId) async {
    setState(() {
      _isLoading = true;
    });

    try {
      final authService = ref.read(authServiceProvider.notifier);
      await authService.deleteUser(userId);

      // Refresh the user list
      await _loadUsers();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User deleted successfully')),
        );
      }
    } catch (e) {
      logger.e('Error deleting user: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error deleting user: $e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}
