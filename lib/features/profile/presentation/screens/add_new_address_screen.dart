import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';
import '../widgets/country_selection_bottom_sheet.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

class AddNewAddressScreen extends StatefulWidget {
  const AddNewAddressScreen({super.key});

  @override
  State<AddNewAddressScreen> createState() => _AddNewAddressScreenState();
}

class _AddNewAddressScreenState extends State<AddNewAddressScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _companyController = TextEditingController();
  final _addressController = TextEditingController();
  final _apartmentController = TextEditingController();
  final _cityController = TextEditingController();
  final _zipCodeController = TextEditingController();
  final _phoneController = TextEditingController();

  String _selectedCountry = 'Country/Region';
  String _selectedState = 'State';
  bool _setAsDefault = false;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _companyController.dispose();
    _addressController.dispose();
    _apartmentController.dispose();
    _cityController.dispose();
    _zipCodeController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                                        color: Colors.white.withValues(alpha: 0.85),
                                        borderRadius: BorderRadius.circular(24),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.05),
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
                                          color: AppDesignSystem.warmBrown,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Enter your delivery details for seamless artisan order fulfillment.',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: AppDesignSystem.warmBrown.withValues(alpha: 0.6),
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
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: _buildTextField(
                                            controller: _lastNameController,
                                            hint: 'Last Name',
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),

                                    _buildTextField(controller: _companyController, hint: 'Company (Optional)'),
                                    const SizedBox(height: 16),

                                    _buildTextField(controller: _addressController, hint: 'Street Address'),
                                    const SizedBox(height: 16),

                                    _buildTextField(
                                      controller: _apartmentController,
                                      hint: 'Apartment, suite, etc (Optional)',
                                    ),
                                    const SizedBox(height: 16),

                                    _buildTextField(controller: _cityController, hint: 'City'),
                                    const SizedBox(height: 16),

                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildDropdownField(
                                            value: _selectedState,
                                            hint: 'State',
                                            onTap: () {
                                              _showStateBottomSheet();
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
                                                  inactiveThumbColor: AppDesignSystem.warmBrown.withValues(alpha: 0.2),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                'Set as default address',
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  color: AppDesignSystem.warmBrown,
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
                                        onPressed: _saveAddress,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppDesignSystem.warmBrown,
                                          foregroundColor: Colors.white,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(14),
                                          ),
                                        ),
                                        child: const Text(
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
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.1)),
          ),
          child: TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            style: TextStyle(color: AppDesignSystem.warmBrown, fontWeight: FontWeight.w600),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(color: AppDesignSystem.warmBrown.withValues(alpha: 0.4), fontSize: 15),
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
                    color: isHint ? AppDesignSystem.warmBrown.withValues(alpha: 0.4) : AppDesignSystem.warmBrown,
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
      backgroundColor: Colors.white,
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

  void _showStateBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      constraints: const BoxConstraints(maxWidth: 540),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Select State',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 20),
              // Sample states - you can expand this list
              ...['California', 'Texas', 'New York', 'Florida', 'Illinois'].map(
                (state) => ListTile(
                  title: Text(state),
                  onTap: () {
                    setState(() {
                      _selectedState = state;
                    });
                    Navigator.pop(context);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _saveAddress() {
    if (_formKey.currentState!.validate()) {
      // Here you would typically save the address to your backend
      // For now, we'll just show a success message and go back
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Address saved successfully!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    }
  }

  Widget _buildAppBar(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.4),
            border: Border(
              bottom: BorderSide(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppDesignSystem.warmBrown, size: 20),
            ),
            title: Text(
              'Add New Address',
              style: AppDesignSystem.titleMedium.copyWith(
                color: AppDesignSystem.warmBrown,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
