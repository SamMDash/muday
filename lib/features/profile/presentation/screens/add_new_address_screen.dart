import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/profile/data/models/address_model.dart';
import 'package:zemen/features/profile/presentation/providers/address_provider.dart';
import 'package:zemen/core/design/app_design_system.dart';
import '../widgets/country_selection_bottom_sheet.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

class AddNewAddressScreen extends ConsumerStatefulWidget {
  const AddNewAddressScreen({super.key});

  @override
  ConsumerState<AddNewAddressScreen> createState() => _AddNewAddressScreenState();
}

class _AddNewAddressScreenState extends ConsumerState<AddNewAddressScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _companyController = TextEditingController();
  final _addressController = TextEditingController();
  final _apartmentController = TextEditingController();
  final _cityController = TextEditingController();
  final _regionController = TextEditingController();
  final _zipCodeController = TextEditingController();
  final _phoneController = TextEditingController();

  String _selectedCountry = 'Country/Region';
  bool _setAsDefault = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _companyController.dispose();
    _addressController.dispose();
    _apartmentController.dispose();
    _cityController.dispose();
    _regionController.dispose();
    _zipCodeController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                _buildAppBar(context),
                Expanded(
                  child: Form(
                    key: _formKey,
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: WebLayout.isDesktopWeb(context) ? 40 : 24,
                        vertical: 24,
                      ),
                      child: Column(
                        children: [
                          Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 720),
                              child: Container(
                                padding: WebLayout.isDesktopWeb(context)
                                    ? const EdgeInsets.all(36)
                                    : EdgeInsets.zero,
                                decoration: WebLayout.isDesktopWeb(context)
                                    ? BoxDecoration(
                                        color: AppDesignSystem.surface,
                                        borderRadius: BorderRadius.circular(24),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppDesignSystem.border,
                                            blurRadius: 24,
                                            offset: const Offset(0, 10),
                                          ),
                                        ],
                                        border: Border.all(
                                          color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                                        ),
                                      )
                                    : null,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    if (WebLayout.isDesktopWeb(context)) ...[
                                      Text(
                                        'SHIPPING ADDRESS',
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 1.5,
                                          color: AppDesignSystem.heading,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Enter your delivery details for seamless artisan order fulfillment.',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: AppDesignSystem.heading.withValues(alpha: 0.6),
                                        ),
                                      ),
                                      const SizedBox(height: 24),
                                    ],
                                    _buildDropdownField(
                                      value: _selectedCountry,
                                      hint: 'Country/Region',
                                      onTap: () {
                                        _showCountryBottomSheet();
                                      },
                                    ),
                                    const SizedBox(height: 16),

                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildTextField(
                                            controller: _firstNameController,
                                            hint: 'First Name',
                                            required: true,
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: _buildTextField(
                                            controller: _lastNameController,
                                            hint: 'Last Name',
                                            required: true,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),

                                    _buildTextField(controller: _companyController, hint: 'Company (Optional)'),
                                    const SizedBox(height: 16),

                                    _buildTextField(controller: _addressController, hint: 'Street Address', required: true),
                                    const SizedBox(height: 16),

                                    _buildTextField(
                                      controller: _apartmentController,
                                      hint: 'Apartment, suite, etc (Optional)',
                                    ),
                                    const SizedBox(height: 16),

                                    _buildTextField(controller: _cityController, hint: 'City', required: true),
                                    const SizedBox(height: 16),

                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildDropdownField(
                                            value: _regionController.text.isEmpty ? 'State / Region' : _regionController.text,
                                            hint: 'State / Region',
                                            onTap: () async {
                                              final value = await _showRegionInput();
                                              if (value != null && mounted) setState(() => _regionController.text = value);
                                            },
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: _buildTextField(
                                            controller: _zipCodeController,
                                            hint: 'Zip code',
                                            keyboardType: TextInputType.number,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),

                                    _buildTextField(
                                      controller: _phoneController,
                                      hint: 'Phone Number',
                                      required: true,
                                      keyboardType: TextInputType.phone,
                                    ),
                                    const SizedBox(height: 24),

                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: BackdropFilter(
                                        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(alpha: 0.3),
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.1)),
                                          ),
                                          child: Row(
                                            children: [
                                              Transform.scale(
                                                scale: 0.8,
                                                child: Switch(
                                                  value: _setAsDefault,
                                                  onChanged: (value) {
                                                    setState(() {
                                                      _setAsDefault = value;
                                                    });
                                                  },
                                                  activeThumbColor: AppDesignSystem.warmGold,
                                                  activeTrackColor: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                                                  inactiveThumbColor: AppDesignSystem.heading.withValues(alpha: 0.2),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                'Set as default address',
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  color: AppDesignSystem.heading,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 32),

                                    SizedBox(
                                      width: double.infinity,
                                      height: 54,
                                      child: ElevatedButton(
                                        onPressed: _isSaving ? null : _saveAddress,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppDesignSystem.heading,
                                          foregroundColor: Colors.white,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(14),
                                          ),
                                        ),
                                        child: _isSaving
                                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                            : const Text(
                                          'SAVE ADDRESS',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 1.2,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (WebLayout.isDesktopWeb(context)) ...[
                            const SizedBox(height: 60),
                            const WebFooter(),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    TextInputType? keyboardType,
    bool required = false,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: Container(
          decoration: BoxDecoration(
            color: AppDesignSystem.surfaceVariant,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.1)),
          ),
          child: TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            validator: required ? (value) => value == null || value.trim().isEmpty ? '$hint is required' : null : null,
            style: TextStyle(color: AppDesignSystem.heading, fontWeight: FontWeight.w600),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(color: AppDesignSystem.heading.withValues(alpha: 0.4), fontSize: 15),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 18,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDropdownField({
    required String value,
    required String hint,
    required VoidCallback onTap,
  }) {
    final isHint = value == hint;
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.1)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    color: isHint ? AppDesignSystem.heading.withValues(alpha: 0.4) : AppDesignSystem.heading,
                    fontSize: 15,
                    fontWeight: isHint ? FontWeight.w400 : FontWeight.w600,
                  ),
                ),
                Icon(Icons.keyboard_arrow_down_rounded, color: AppDesignSystem.warmGold, size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showCountryBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppDesignSystem.surface,
      constraints: const BoxConstraints(maxWidth: 540),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return CountrySelectionBottomSheet(
          onCountrySelected: (country) {
            setState(() {
              _selectedCountry = country;
            });
            Navigator.pop(context);
          },
        );
      },
    );
  }

  Future<String?> _showRegionInput() async {
    final controller = TextEditingController(text: _regionController.text);
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppDesignSystem.surface,
        title: const Text('State / Region'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Enter state, region or province'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('Apply')),
        ],
      ),
    );
    controller.dispose();
    return value;
  }

  Future<void> _saveAddress() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCountry == 'Country/Region') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a country or region.')),
      );
      return;
    }
    setState(() => _isSaving = true);
    final now = DateTime.now();
    final address = AddressModel(
      id: '',
      userId: '',
      fullName: '${_firstNameController.text.trim()} ${_lastNameController.text.trim()}',
      phoneNumber: _phoneController.text.trim(),
      addressLine1: _addressController.text.trim(),
      addressLine2: _apartmentController.text.trim().isEmpty ? null : _apartmentController.text.trim(),
      city: _cityController.text.trim(),
      state: _regionController.text.trim(),
      postalCode: _zipCodeController.text.trim(),
      country: _selectedCountry,
      isDefault: _setAsDefault,
      createdAt: now,
      updatedAt: now,
    );
    final success = await ref.read(addressProvider.notifier).createAddress(address);
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Address added successfully')));
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not save the address. Please try again.')));
    }
  }

  Widget _buildAppBar(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          decoration: BoxDecoration(
            color: AppDesignSystem.background,
            border: Border(
              bottom: BorderSide(
                color: AppDesignSystem.border,
                width: 1,
              ),
            ),
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppDesignSystem.heading, size: 20),
            ),
            title: Text(
              'Add New Address',
              style: AppDesignSystem.titleMedium.copyWith(
                color: AppDesignSystem.heading,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
