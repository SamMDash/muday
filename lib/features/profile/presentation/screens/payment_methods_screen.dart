import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/profile/data/models/payment_method_model.dart';
import 'package:zemen/features/profile/presentation/providers/payment_method_provider.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

class PaymentMethodsScreen extends ConsumerStatefulWidget {
  const PaymentMethodsScreen({super.key});

  @override
  ConsumerState<PaymentMethodsScreen> createState() =>
      _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends ConsumerState<PaymentMethodsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(paymentMethodProvider.notifier).fetchPaymentMethods();
    });
  }

  @override
  Widget build(BuildContext context) {
    final paymentState = ref.watch(paymentMethodProvider);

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
                _buildAppBar(),
                Padding(
                  padding: EdgeInsets.fromLTRB(AppDesignSystem.getResponsivePadding(context).left, 8, AppDesignSystem.getResponsivePadding(context).left, 16),
                  child: Text(
                    'Saved card details are for reference. Checkout card payments are processed separately.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppDesignSystem.onSurfaceSecondary,
                    ),
                  ),
                ),
                Expanded(
                  child: paymentState.isLoading && paymentState.paymentMethods.isEmpty
                      ? Center(child: CircularProgressIndicator(color: AppDesignSystem.warmGold))
                      : paymentState.error != null &&
                          paymentState.paymentMethods.isEmpty
                      ? _buildErrorView(paymentState.error!)
                      : paymentState.paymentMethods.isEmpty
                      ? _buildEmptyView()
                      : _buildPaymentMethodsList(paymentState.paymentMethods),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddEditPaymentMethodDialog(context, null),
        backgroundColor: AppDesignSystem.primary,
        icon: Icon(Icons.add, color: AppDesignSystem.onPrimary),
        label: Text(
          'Add card details',
          style: TextStyle(
            color: AppDesignSystem.onPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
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
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppDesignSystem.heading, size: 20),
              onPressed: () => context.pop(),
            ),
            centerTitle: true,
            title: Text(
              'SAVED PAYMENT DETAILS',
              style: AppDesignSystem.titleMedium.copyWith(
                color: AppDesignSystem.heading,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.0,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorView(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: AppDesignSystem.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Error',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed:
                  () =>
                      ref
                          .read(paymentMethodProvider.notifier)
                          .fetchPaymentMethods(),
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppDesignSystem.primary,
                foregroundColor: AppDesignSystem.onPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
                border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.2), width: 2),
              ),
              child: Icon(
                Icons.credit_card_outlined,
                size: 60,
                color: AppDesignSystem.warmGold,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No saved card details',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              'Save card details for reference. Card checkout is processed separately through the payment provider.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentMethodsList(List<PaymentMethodModel> methods) {
    final isDesktop = WebLayout.isDesktopWeb(context);

    if (isDesktop) {
      return RefreshIndicator(
        onRefresh: () => ref.read(paymentMethodProvider.notifier).fetchPaymentMethods(),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            WebLayout.constrain(
              Padding(
                padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.getResponsivePadding(context).left, vertical: 20),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 880),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            Text(
                              'SAVED CARD DETAILS (${methods.length})',
                              style: AppDesignSystem.titleMedium.copyWith(
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.5,
                                color: AppDesignSystem.heading,
                              ),
                            ),
                            ElevatedButton.icon(
                              onPressed: () => _showAddEditPaymentMethodDialog(context, null),
                              icon: const Icon(Icons.add, size: 16),
                              label: const Text('Add Payment Method'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppDesignSystem.primary,
                                foregroundColor: AppDesignSystem.onPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Column(children: methods.map(_buildPaymentMethodCard).toList()),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const WebFooter(),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh:
          () => ref.read(paymentMethodProvider.notifier).fetchPaymentMethods(),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: methods.length,
        itemBuilder: (context, index) {
          final method = methods[index];
          return _buildPaymentMethodCard(method);
        },
      ),
    );
  }

  Widget _buildPaymentMethodCard(PaymentMethodModel method) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: AppDesignSystem.surface.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color:
                  method.isDefault
                      ? AppDesignSystem.warmGold
                      : AppDesignSystem.warmGold.withValues(alpha: 0.1),
              width: method.isDefault ? 1.5 : 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppDesignSystem.surfaceContainer,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: _getCardBrandIcon(method.cardBrand),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        method.type == 'card'
                            ? method.cardBrand?.toUpperCase() ?? 'CARD'
                            : method.bankName ?? 'Bank Account',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppDesignSystem.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        method.maskedNumber,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                if (method.isDefault)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'Default',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppDesignSystem.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  method.cardholderName,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                ),
                if (method.expiryMonth != null &&
                    method.expiryYear != null) ...[
                  const Spacer(),
                  Text(
                    'Expires ${method.expiryMonth}/${method.expiryYear}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppDesignSystem.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Row(
              children: [
                if (!method.isDefault)
                  TextButton.icon(
                    onPressed: () => _setDefaultPaymentMethod(method.id),
                    icon: const Icon(Icons.check_circle_outline, size: 16),
                    label: const Text('Set as Default'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppDesignSystem.primary,
                    ),
                  ),
                if (!method.isDefault) const SizedBox(width: 8),
                TextButton.icon(
                  onPressed:
                      () => _showAddEditPaymentMethodDialog(context, method),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppDesignSystem.primary,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => _deletePaymentMethod(method),
                  icon: Icon(
                    Icons.delete_outline,
                    color: AppDesignSystem.error,
                  ),
                  tooltip: 'Delete',
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  ),
);
}

  Widget _getCardBrandIcon(String? brand) {
    IconData icon;
    Color color;

    switch (brand?.toLowerCase()) {
      case 'visa':
        icon = Icons.credit_card;
        color = AppDesignSystem.info;
        break;
      case 'mastercard':
        icon = Icons.credit_card;
        color = AppDesignSystem.warning;
        break;
      case 'amex':
      case 'american express':
        icon = Icons.credit_card;
        color = AppDesignSystem.primaryVariant;
        break;
      default:
        icon = Icons.credit_card;
        color = AppDesignSystem.onSurfaceVariant;
    }

    return Icon(icon, color: color, size: 20);
  }

  Future<void> _setDefaultPaymentMethod(String methodId) async {
    final result = await ref
        .read(paymentMethodProvider.notifier)
        .setDefaultPaymentMethod(methodId);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result
                ? 'Default payment method updated'
                : 'Failed to update default payment method',
          ),
          backgroundColor: result ? AppDesignSystem.success : AppDesignSystem.error,
        ),
      );
    }
  }

  Future<void> _deletePaymentMethod(PaymentMethodModel method) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Delete Payment Method'),
            content: Text(
              'Are you sure you want to delete this payment method?\n\n${method.displayName}',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                style: TextButton.styleFrom(
                  foregroundColor: AppDesignSystem.error,
                ),
                child: const Text('Delete'),
              ),
            ],
          ),
    );

    if (confirmed == true) {
      final result = await ref
          .read(paymentMethodProvider.notifier)
          .deletePaymentMethod(method.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result
                  ? 'Payment method deleted successfully'
                  : 'Failed to delete payment method',
            ),
            backgroundColor: result ? AppDesignSystem.success : AppDesignSystem.error,
          ),
        );
      }
    }
  }

  void _showAddEditPaymentMethodDialog(
    BuildContext context,
    PaymentMethodModel? method,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddEditPaymentMethodSheet(method: method),
    );
  }
}

class AddEditPaymentMethodSheet extends ConsumerStatefulWidget {
  final PaymentMethodModel? method;

  const AddEditPaymentMethodSheet({super.key, this.method});

  @override
  ConsumerState<AddEditPaymentMethodSheet> createState() =>
      _AddEditPaymentMethodSheetState();
}

class _AddEditPaymentMethodSheetState
    extends ConsumerState<AddEditPaymentMethodSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _cardholderNameController;
  late TextEditingController _cardNumberController;
  late TextEditingController _expiryMonthController;
  late TextEditingController _expiryYearController;
  String _selectedType = 'card';
  String _selectedBrand = 'visa';
  bool _isDefault = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _cardholderNameController = TextEditingController(
      text: widget.method?.cardholderName ?? '',
    );
    _cardNumberController = TextEditingController(
      text: widget.method?.cardNumber ?? '',
    );
    _expiryMonthController = TextEditingController(
      text: widget.method?.expiryMonth ?? '',
    );
    _expiryYearController = TextEditingController(
      text: widget.method?.expiryYear ?? '',
    );
    _selectedType = widget.method?.type ?? 'card';
    _selectedBrand = widget.method?.cardBrand ?? 'visa';
    _isDefault = widget.method?.isDefault ?? false;
  }

  @override
  void dispose() {
    _cardholderNameController.dispose();
    _cardNumberController.dispose();
    _expiryMonthController.dispose();
    _expiryYearController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.method == null
                            ? 'Add Payment Method'
                            : 'Edit Payment Method',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _cardholderNameController,
                  decoration: const InputDecoration(
                    labelText: 'Cardholder Name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator:
                      (value) =>
                          value?.isEmpty ?? true
                              ? 'Please enter cardholder name'
                              : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _cardNumberController,
                  decoration: const InputDecoration(
                    labelText: 'Card Number (Last 4 digits)',
                    prefixIcon: Icon(Icons.credit_card),
                    hintText: '1234',
                  ),
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (value) {
                    if (value?.isEmpty ?? true) {
                      return 'Please enter last 4 digits';
                    }
                    if (value!.length != 4) {
                      return 'Please enter exactly 4 digits';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _expiryMonthController,
                        decoration: const InputDecoration(
                          labelText: 'Expiry Month',
                          hintText: 'MM',
                          prefixIcon: Icon(Icons.calendar_today),
                        ),
                        keyboardType: TextInputType.number,
                        maxLength: 2,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        validator: (value) {
                          if (value?.isEmpty ?? true) {
                            return 'Required';
                          }
                          final month = int.tryParse(value!);
                          if (month == null || month < 1 || month > 12) {
                            return 'Invalid month';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _expiryYearController,
                        decoration: const InputDecoration(
                          labelText: 'Expiry Year',
                          hintText: 'YY',
                          prefixIcon: Icon(Icons.calendar_today),
                        ),
                        keyboardType: TextInputType.number,
                        maxLength: 2,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        validator:
                            (value) =>
                                value?.isEmpty ?? true ? 'Required' : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _selectedBrand,
                  decoration: const InputDecoration(
                    labelText: 'Card Brand',
                    prefixIcon: Icon(Icons.credit_card),
                  ),
                  items:
                      ['visa', 'mastercard', 'amex', 'other']
                          .map(
                            (brand) => DropdownMenuItem(
                              value: brand,
                              child: Text(brand.toUpperCase()),
                            ),
                          )
                          .toList(),
                  onChanged: (value) => setState(() => _selectedBrand = value!),
                ),
                const SizedBox(height: 16),
                CheckboxListTile(
                  value: _isDefault,
                  onChanged: (value) => setState(() => _isDefault = value!),
                  title: const Text('Set as default payment method'),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _savePaymentMethod,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppDesignSystem.primary,
                      foregroundColor: AppDesignSystem.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child:
                        _isLoading
                            ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                            : Text(
                              widget.method == null
                                  ? 'Add Payment Method'
                                  : 'Update Payment Method',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _savePaymentMethod() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final method = PaymentMethodModel(
      id: widget.method?.id ?? '',
      userId: widget.method?.userId ?? '',
      type: _selectedType,
      cardholderName: _cardholderNameController.text.trim(),
      cardNumber: _cardNumberController.text.trim(),
      expiryMonth: _expiryMonthController.text.trim(),
      expiryYear: _expiryYearController.text.trim(),
      cardBrand: _selectedBrand,
      isDefault: _isDefault,
      createdAt: widget.method?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );

    bool result;
    if (widget.method == null) {
      result = await ref
          .read(paymentMethodProvider.notifier)
          .createPaymentMethod(method);
    } else {
      result = await ref
          .read(paymentMethodProvider.notifier)
          .updatePaymentMethod(widget.method!.id, method);
    }

    if (mounted) {
      setState(() => _isLoading = false);

      if (result) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.method == null
                  ? 'Payment method added successfully'
                  : 'Payment method updated successfully',
            ),
            backgroundColor: AppDesignSystem.success,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.method == null
                  ? 'Failed to add payment method'
                  : 'Failed to update payment method',
            ),
            backgroundColor: AppDesignSystem.error,
          ),
        );
      }
    }
  }
}
