import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/core/design/app_design_system.dart';

class EditSellerProfileScreen extends ConsumerStatefulWidget {
  const EditSellerProfileScreen({super.key});

  @override
  ConsumerState<EditSellerProfileScreen> createState() =>
      _EditSellerProfileScreenState();
}

class _EditSellerProfileScreenState
    extends ConsumerState<EditSellerProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  // Business Information
  final _businessNameController = TextEditingController();
  final _businessDescriptionController = TextEditingController();
  String? _selectedCategory;

  // Business Address
  final _streetController = TextEditingController();
  final _cityController = TextEditingController();
  final _regionController = TextEditingController();
  final _phoneController = TextEditingController();

  // Social Media
  final _instagramController = TextEditingController();
  final _facebookController = TextEditingController();
  final _telegramController = TextEditingController();

  // Specialties
  final List<String> _specialties = [];
  final _specialtyController = TextEditingController();

  // Business Hours
  final Map<String, Map<String, String>> _businessHours = {
    'monday': {'open': '09:00', 'close': '17:00'},
    'tuesday': {'open': '09:00', 'close': '17:00'},
    'wednesday': {'open': '09:00', 'close': '17:00'},
    'thursday': {'open': '09:00', 'close': '17:00'},
    'friday': {'open': '09:00', 'close': '17:00'},
    'saturday': {'open': '09:00', 'close': '17:00'},
    'sunday': {'open': 'Closed', 'close': 'Closed'},
  };

  final List<String> _categories = [
    'HABESHA KEMIS',
    'CHIFFON',
    'LEATHER',
    'JEWELLERY',
  ];

  @override
  void initState() {
    super.initState();
    _loadSellerData();
  }

  void _loadSellerData() {
    final user = ref.read(authServiceProvider).user;
    final sellerProfile = user?.sellerProfile;

    if (sellerProfile != null) {
      _businessNameController.text = sellerProfile['businessName'] ?? '';
      _businessDescriptionController.text =
          sellerProfile['businessDescription'] ?? '';
      _selectedCategory = sellerProfile['businessCategory'];

      final address = sellerProfile['businessAddress'];
      if (address != null) {
        _streetController.text = address['street'] ?? '';
        _cityController.text = address['city'] ?? '';
        _regionController.text = address['region'] ?? '';
        _phoneController.text = address['phone'] ?? '';
      }

      final socialMedia = sellerProfile['socialMedia'];
      if (socialMedia != null) {
        _instagramController.text = socialMedia['instagram'] ?? '';
        _facebookController.text = socialMedia['facebook'] ?? '';
        _telegramController.text = socialMedia['telegram'] ?? '';
      }

      final specialties = sellerProfile['specialties'];
      if (specialties != null && specialties is List) {
        _specialties.addAll(List<String>.from(specialties));
      }

      final businessHours = sellerProfile['businessHours'];
      if (businessHours != null && businessHours is Map) {
        businessHours.forEach((day, hours) {
          if (hours is Map && _businessHours.containsKey(day)) {
            _businessHours[day]!['open'] = hours['open'] ?? '09:00';
            _businessHours[day]!['close'] = hours['close'] ?? '17:00';
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _businessNameController.dispose();
    _businessDescriptionController.dispose();
    _streetController.dispose();
    _cityController.dispose();
    _regionController.dispose();
    _phoneController.dispose();
    _instagramController.dispose();
    _facebookController.dispose();
    _telegramController.dispose();
    _specialtyController.dispose();
    super.dispose();
  }

  void _addSpecialty() {
    final specialty = _specialtyController.text.trim();
    if (specialty.isNotEmpty && !_specialties.contains(specialty)) {
      setState(() {
        _specialties.add(specialty);
        _specialtyController.clear();
      });
    }
  }

  void _removeSpecialty(String specialty) {
    setState(() {
      _specialties.remove(specialty);
    });
  }

  Future<void> _saveSellerProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final authService = ref.read(authServiceProvider.notifier);

      final success = await authService.updateProfile(
        businessName: _businessNameController.text.trim(),
        businessCategory: _selectedCategory,
        businessDescription: _businessDescriptionController.text.trim(),
        businessAddress: {
          'street': _streetController.text.trim(),
          'city': _cityController.text.trim(),
          'region': _regionController.text.trim(),
          'phone': _phoneController.text.trim(),
        },
        socialMedia: {
          'instagram': _instagramController.text.trim(),
          'facebook': _facebookController.text.trim(),
          'telegram': _telegramController.text.trim(),
        },
        specialties: _specialties,
        businessHours: _businessHours,
      );

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Seller profile updated successfully')),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update seller profile: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          'Edit Seller Profile',
          style: AppDesignSystem.headlineSmall.copyWith(
            color: Colors.black,
            fontWeight: FontWeight.w600,
          ),
        ),
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back, color: Colors.black),
        ),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _saveSellerProfile,
            child: Text(
              'Save',
              style: AppDesignSystem.bodyLarge.copyWith(
                color: AppDesignSystem.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildBusinessInfoSection(),
                      const SizedBox(height: 32),
                      _buildBusinessAddressSection(),
                      const SizedBox(height: 32),
                      _buildSocialMediaSection(),
                      const SizedBox(height: 32),
                      _buildSpecialtiesSection(),
                      const SizedBox(height: 32),
                      _buildBusinessHoursSection(),
                    ],
                  ),
                ),
              ),
    );
  }

  Widget _buildBusinessInfoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Business Information',
          style: AppDesignSystem.titleMedium.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _businessNameController,
          decoration: InputDecoration(
            labelText: 'Business Name',
            hintText: 'e.g., Dalga Leather Works',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            filled: true,
            fillColor: AppDesignSystem.surface,
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Business name is required';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          initialValue: _selectedCategory,
          decoration: InputDecoration(
            labelText: 'Business Category',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            filled: true,
            fillColor: AppDesignSystem.surface,
          ),
          items:
              _categories.map((category) {
                return DropdownMenuItem(value: category, child: Text(category));
              }).toList(),
          onChanged: (value) {
            setState(() {
              _selectedCategory = value;
            });
          },
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please select a business category';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _businessDescriptionController,
          decoration: InputDecoration(
            labelText: 'Business Description',
            hintText: 'Describe your business and what you offer...',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            filled: true,
            fillColor: AppDesignSystem.surface,
          ),
          maxLines: 3,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Business description is required';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildBusinessAddressSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Business Address',
          style: AppDesignSystem.titleMedium.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _streetController,
          decoration: InputDecoration(
            labelText: 'Street Address',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            filled: true,
            fillColor: AppDesignSystem.surface,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _cityController,
                decoration: InputDecoration(
                  labelText: 'City',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  filled: true,
                  fillColor: AppDesignSystem.surface,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: TextFormField(
                controller: _regionController,
                decoration: InputDecoration(
                  labelText: 'Region',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  filled: true,
                  fillColor: AppDesignSystem.surface,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _phoneController,
          decoration: InputDecoration(
            labelText: 'Phone Number',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            filled: true,
            fillColor: AppDesignSystem.surface,
          ),
          keyboardType: TextInputType.phone,
        ),
      ],
    );
  }

  Widget _buildSocialMediaSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Social Media (Optional)',
          style: AppDesignSystem.titleMedium.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _instagramController,
          decoration: InputDecoration(
            labelText: 'Instagram',
            hintText: '@yourbusiness',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            filled: true,
            fillColor: AppDesignSystem.surface,
          ),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _facebookController,
          decoration: InputDecoration(
            labelText: 'Facebook',
            hintText: 'facebook.com/yourbusiness',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            filled: true,
            fillColor: AppDesignSystem.surface,
          ),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _telegramController,
          decoration: InputDecoration(
            labelText: 'Telegram',
            hintText: '@yourchannel',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            filled: true,
            fillColor: AppDesignSystem.surface,
          ),
        ),
      ],
    );
  }

  Widget _buildSpecialtiesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Specialties',
          style: AppDesignSystem.titleMedium.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _specialtyController,
                decoration: InputDecoration(
                  labelText: 'Add Specialty',
                  hintText: 'e.g., Handcrafted leather bags',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  filled: true,
                  fillColor: AppDesignSystem.surface,
                ),
                onFieldSubmitted: (_) => _addSpecialty(),
              ),
            ),
            const SizedBox(width: 16),
            ElevatedButton(
              onPressed: _addSpecialty,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppDesignSystem.primary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Add'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children:
              _specialties.map((specialty) {
                return Chip(
                  label: Text(specialty),
                  deleteIcon: const Icon(Icons.close, size: 16),
                  onDeleted: () => _removeSpecialty(specialty),
                  backgroundColor: AppDesignSystem.surface,
                );
              }).toList(),
        ),
      ],
    );
  }

  Widget _buildBusinessHoursSection() {
    final days = [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Business Hours',
          style: AppDesignSystem.titleMedium.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        ...days.map((day) {
          final dayName = day[0].toUpperCase() + day.substring(1);
          final hours = _businessHours[day]!;

          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              children: [
                SizedBox(
                  width: 100,
                  child: Text(dayName, style: AppDesignSystem.bodyLarge),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    initialValue: hours['open'],
                    decoration: InputDecoration(
                      labelText: 'Open',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      filled: true,
                      fillColor: AppDesignSystem.surface,
                    ),
                    onChanged: (value) {
                      hours['open'] = value;
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    initialValue: hours['close'],
                    decoration: InputDecoration(
                      labelText: 'Close',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      filled: true,
                      fillColor: AppDesignSystem.surface,
                    ),
                    onChanged: (value) {
                      hours['close'] = value;
                    },
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}
