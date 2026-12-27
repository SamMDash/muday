import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/auth/services/auth_service.dart';

class AccountDeletionConfirmationScreen extends ConsumerStatefulWidget {
  const AccountDeletionConfirmationScreen({super.key, required this.token});
  final String token;

  @override
  ConsumerState<AccountDeletionConfirmationScreen> createState() =>
      _AccountDeletionConfirmationScreenState();
}

class _AccountDeletionConfirmationScreenState
    extends ConsumerState<AccountDeletionConfirmationScreen> {
  bool _processing = false;
  bool _completed = false;
  String? _error;

  Future<void> _confirm() async {
    if (_processing || widget.token.isEmpty) return;
    setState(() { _processing = true; _error = null; });
    final success = await ref
        .read(authServiceProvider.notifier)
        .confirmAccountDeletion(widget.token);
    if (!mounted) return;
    setState(() { _processing = false; _completed = success; });
    if (success) {
      context.go('/login');
    } else {
      setState(() {
        _error = 'This link may have expired or already been used. Your account was not confirmed as deleted. Request a new link or contact support.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final validToken = RegExp(r'^[a-f0-9]{64}$').hasMatch(widget.token);
    return Scaffold(
      appBar: AppBar(title: const Text('Account deletion')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _completed ? Icons.check_circle_outline : Icons.warning_amber_rounded,
                    size: 58,
                    color: _completed ? Colors.green : AppDesignSystem.error,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    _completed ? 'Account deleted' : 'Confirm permanent deletion',
                    style: theme.textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _completed
                        ? 'Your MUDAY account has been deleted.'
                        : 'This action permanently deletes your account and associated personal data. Historical orders may be retained in anonymized form. This confirmation link expires after 30 minutes and can be used only once.',
                    textAlign: TextAlign.center,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Text(_error!, style: TextStyle(color: theme.colorScheme.error), textAlign: TextAlign.center),
                  ],
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: validToken && !_processing && !_completed ? _confirm : null,
                      child: _processing
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text('Confirm permanent deletion'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: _processing ? null : () => context.go('/'),
                    child: const Text('Cancel and keep my account'),
                  ),
                  if (!validToken)
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Text('This confirmation link is invalid or incomplete.'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
