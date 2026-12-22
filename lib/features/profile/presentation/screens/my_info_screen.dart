import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import 'package:zemen/shared/services/seller_service.dart';
import 'dart:io';
import '../../../auth/services/auth_service.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

class MyInfoScreen extends ConsumerStatefulWidget {
  const MyInfoScreen({super.key});

  @override
  ConsumerState<MyInfoScreen> createState() => _MyInfoScreenState();
}

class _MyInfoScreenState extends ConsumerState<MyInfoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _personalPhoneController = TextEditingController();

  final _businessNameController = TextEditingController();
  final _businessDescriptionController = TextEditingController();
  final _streetController = TextEditingController();
  final _cityController = TextEditingController();
  final _regionController = TextEditingController();
  final _businessPhoneController = TextEditingController();
  final _instagramController = TextEditingController();
  final _facebookController = TextEditingController();
  final _telegramController = TextEditingController();
  final _websiteController = TextEditingController();
  final _specialtyController = TextEditingController();

  final List<String> _categories =
      List<String>.unmodifiable(SellerService.supportedCategories);

  String? _selectedCategory;
  final List<String> _specialties = [];
  File? _selectedImage;
  bool _isSaving = false;
  String? _loadedUserId;

  @override
  void initState() {
    super.initState();
    _loadFromUser();
  }

  void _loadFromUser() {
    final user = ref.read(authServiceProvider).user;
    if (user == null) return;

    _loadedUserId = user.id;

    _nameController.text = user.name;
    _emailController.text = user.email;
    _personalPhoneController.text = user.phoneNumber ?? '';

    if (user.isSeller) {
      final sellerProfile = user.sellerProfile ?? {};
      _businessNameController.text = '${sellerProfile['businessName'] ?? ''}';
      _businessDescriptionController.text =
          '${sellerProfile['businessDescription'] ?? ''}';
      final rawCategory = '${sellerProfile['businessCategory'] ?? ''}';
      final normalizedCategory = SellerService.normalizeCategoryForComparison(
        rawCategory,
      );
      _selectedCategory =
          _categories.contains(normalizedCategory) ? normalizedCategory : null;

      final address = sellerProfile['businessAddress'] as Map<String, dynamic>?;
      _streetController.text = '${address?['street'] ?? ''}';
      _cityController.text = '${address?['city'] ?? ''}';
      _regionController.text = '${address?['region'] ?? ''}';
      _businessPhoneController.text = '${address?['phone'] ?? ''}';

      final social = sellerProfile['socialMedia'] as Map<String, dynamic>?;
      _instagramController.text = '${social?['instagram'] ?? ''}';
      _facebookController.text = '${social?['facebook'] ?? ''}';
      _telegramController.text = '${social?['telegram'] ?? ''}';
      _websiteController.text = '${sellerProfile['website'] ?? ''}';

      final specialties = sellerProfile['specialties'];
      if (specialties is List) {
        _specialties
          ..clear()
          ..addAll(specialties.map((e) => '$e').where((e) => e.isNotEmpty));
      }
    }
  }

  void _syncFormFromUserIfNeeded() {
    final user = ref.read(authServiceProvider).user;
    if (user == null || _loadedUserId == user.id) return;

    _loadFromUser();
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _personalPhoneController.dispose();
    _businessNameController.dispose();
    _businessDescriptionController.dispose();
    _streetController.dispose();
    _cityController.dispose();
    _regionController.dispose();
    _businessPhoneController.dispose();
    _instagramController.dispose();
    _facebookController.dispose();
    _telegramController.dispose();
    _websiteController.dispose();
    _specialtyController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null || !mounted) return;
    setState(() => _selectedImage = File(picked.path));
  }

  Future<void> _removeProfilePhoto() async {
    setState(() => _isSaving = true);
    try {
      await ref.read(authServiceProvider.notifier).updateProfile(photoUrl: '');
      if (!mounted) return;
      setState(() => _selectedImage = null);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Profile photo removed')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to remove photo: $e')));
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _addSpecialty() {
    final text = _specialtyController.text.trim();
    if (text.isEmpty || _specialties.contains(text)) return;
    setState(() {
      _specialties.add(text);
      _specialtyController.clear();
    });
  }

  Future<String?> _requestEmailChangeNonce() async {
    final auth = ref.read(authServiceProvider.notifier);
    final sent = await auth.requestReauthentication();
    if (!sent || !mounted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not send a verification code. Please try again.')),
        );
      }
      return null;
    }

    final controller = TextEditingController();
    final nonce = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Verify your identity'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Enter the six-digit code sent to your current email address.'),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: const InputDecoration(
                labelText: 'Verification code',
                hintText: '000000',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (nonce == null || !RegExp(r'^\\d{6}
    if (!_formKey.currentState!.validate()) return;
    final user = ref.read(authServiceProvider).user;
    if (user == null) return;

    setState(() => _isSaving = true);
    try {
      final auth = ref.read(authServiceProvider.notifier);
      final emailChangeRequested =
          _emailController.text.trim().toLowerCase() != user.email.toLowerCase();
      String? emailChangeNonce;
      if (emailChangeRequested) {
        emailChangeNonce = await _requestEmailChangeNonce();
        if (emailChangeNonce == null) return;
      }

      if (_selectedImage != null) {
        await auth.uploadProfilePicture(XFile(_selectedImage!.path));
      }

      final success = await auth.updateProfile(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        emailChangeNonce: emailChangeNonce,
        phoneNumber: _personalPhoneController.text.trim().isEmpty ? null : _personalPhoneController.text.trim(),
        businessName:
            user.isSeller ? _businessNameController.text.trim() : null,
        businessCategory:
          user.isSeller && _selectedCategory != null
            ? SellerService.normalizeCategoryForComparison(
              _selectedCategory!,
            )
            : null,
        businessDescription:
            user.isSeller ? _businessDescriptionController.text.trim() : null,
        website: user.isSeller ? _websiteController.text.trim() : null,
        businessAddress:
            user.isSeller
                ? {
                  'street': _streetController.text.trim(),
                  'city': _cityController.text.trim(),
                  'region': _regionController.text.trim(),
                  'phone': _businessPhoneController.text.trim(),
                }
                : null,
        socialMedia:
            user.isSeller
                ? {
                  'instagram': _instagramController.text.trim(),
                  'facebook': _facebookController.text.trim(),
                  'telegram': _telegramController.text.trim(),
                }
                : null,
        specialties: user.isSeller ? List<String>.from(_specialties) : null,
      );

      if (!mounted) return;
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              emailChangeRequested
                  ? 'Profile updated. Confirm the email-change link sent to your new address.'
                  : 'Profile updated successfully',
            ),
          ),
        );
        context.pop();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to update profile')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to update profile: $e')));
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authServiceProvider);
    final user = authState.user;
    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncFormFromUserIfNeeded();
    });

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                _buildAppBar(context, user.isSeller),
                Expanded(
                  child: Form(
                    key: _formKey,
                    child: ListView(
                      padding: EdgeInsets.symmetric(
                        horizontal: AppDesignSystem.getResponsivePadding(context).left,
                        vertical: 16,
                      ),
                      children: [
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 760),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildProfilePhotoSection(user),
                                const SizedBox(height: 32),
                                _sectionTitle('Basic Information'),
                        _textField(
                          controller: _nameController,
                          label: 'Full Name',
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Name is required';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        _textField(
                          controller: _emailController,
                          label: 'Email',
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Email is required';
                            }
                            if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value.trim())) {
                              return 'Please enter a valid email';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        _textField(
                          controller: _personalPhoneController,
                          label: 'Phone Number',
                          keyboardType: TextInputType.phone,
                        ),

                        if (user.isSeller) ...[
                          const SizedBox(height: 32),
                          _sectionTitle('Seller Profile'),
                          _textField(
                            controller: _businessNameController,
                            label: 'Business Name',
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedCategory,
                            decoration: _inputDecoration('Business Category'),
                            items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                            onChanged: (val) => setState(() => _selectedCategory = val),
                          ),
                          const SizedBox(height: 16),
                          _textField(
                            controller: _businessDescriptionController,
                            label: 'Business Description',
                            maxLines: 3,
                          ),
                          const SizedBox(height: 16),
                          _textField(
                            controller: _websiteController,
                            label: 'Website',
                            keyboardType: TextInputType.url,
                          ),

                          const SizedBox(height: 32),
                          _sectionTitle('Business Address'),
                          _textField(
                            controller: _streetController,
                            label: 'Street',
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: _textField(
                                  controller: _cityController,
                                  label: 'City',
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _textField(
                                  controller: _regionController,
                                  label: 'Region',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _textField(
                            controller: _businessPhoneController,
                            label: 'Business Phone',
                            keyboardType: TextInputType.phone,
                          ),

                          const SizedBox(height: 32),
                          _sectionTitle('Social Media'),
                          _textField(
                            controller: _instagramController,
                            label: 'Instagram',
                          ),
                          const SizedBox(height: 16),
                          _textField(
                            controller: _facebookController,
                            label: 'Facebook',
                          ),
                          const SizedBox(height: 16),
                          _textField(
                            controller: _telegramController,
                            label: 'Telegram',
                          ),

                          const SizedBox(height: 32),
                          _sectionTitle('Specialties'),
                          Row(
                            children: [
                              Expanded(
                                child: _textField(
                                  controller: _specialtyController,
                                  label: 'Add a specialty',
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                onPressed: _addSpecialty,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppDesignSystem.warmGold,
                                  foregroundColor: AppDesignSystem.heading,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                child: const Text('Add'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children:
                                _specialties
                                    .map(
                                      (s) => Chip(
                                        label: Text(s, style: const TextStyle(fontSize: 12)),
                                        backgroundColor: AppDesignSystem.warmGold.withValues(alpha: 0.1),
                                        side: BorderSide(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
                                        deleteIcon: Icon(Icons.close, size: 14, color: AppDesignSystem.heading),
                                        onDeleted:
                                            () => setState(() => _specialties.remove(s)),
                                      ),
                                    )
                                    .toList(),
                          ),
                        ],
                        const SizedBox(height: 48),
                      ],
                    ),
                  ),
                ),
                if (WebLayout.isDesktopWeb(context)) ...[
                  const SizedBox(height: 32),
                  const WebFooter(),
                ],
              ],
            ),
          ),
        ),
              ],
            ),
          ),
          
          if (_isSaving)
            Positioned.fill(
              child: Container(
                color: AppDesignSystem.onSurface.withValues(alpha: 0.16),
                child: Center(child: CircularProgressIndicator(color: AppDesignSystem.primary)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAppBar(BuildContext context, bool isSeller) {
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
              onPressed: () => context.pop(),
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppDesignSystem.heading, size: 20),
            ),
            centerTitle: true,
            title: Text(
              isSeller ? 'EDIT SELLER PROFILE' : 'MY INFO',
              style: AppDesignSystem.titleMedium.copyWith(
                color: AppDesignSystem.heading,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.0,
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: TextButton(
                  onPressed: _isSaving ? null : _save,
                  child: Text(
                    'SAVE',
                    style: TextStyle(
                      color: AppDesignSystem.warmGold,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfilePhotoSection(user) {
    final hasRemotePhoto = (user.photoUrl ?? '').isNotEmpty;
    return Column(
      children: [
        CircleAvatar(
          radius: 48,
          backgroundImage:
              _selectedImage != null
                  ? FileImage(_selectedImage!)
                  : (hasRemotePhoto
                      ? NetworkImage(
                        normalizeImageUrlForDisplay(user.photoUrl!),
                      )
                      : null),
          child:
              _selectedImage == null && !hasRemotePhoto
                  ? const Icon(Icons.person, size: 48)
                  : null,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _isSaving ? null : _pickImage,
              icon: const Icon(Icons.image_outlined),
              label: const Text('Change Photo'),
            ),
            if (hasRemotePhoto || _selectedImage != null)
              OutlinedButton.icon(
                onPressed: _isSaving ? null : _removeProfilePhoto,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Remove'),
              ),
          ],
        ),
      ],
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontWeight: FontWeight.w900,
          fontSize: 12,
          letterSpacing: 1.2,
          color: AppDesignSystem.heading.withValues(alpha: 0.6),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: AppDesignSystem.heading.withValues(alpha: 0.6)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppDesignSystem.warmGold.withValues(alpha: 0.1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppDesignSystem.warmGold),
      ),
      filled: true,
      fillColor: AppDesignSystem.surfaceVariant,
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
      decoration: _inputDecoration(label),
    );
  }
}
).hasMatch(nonce)) {
      if (mounted && nonce != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter the six-digit verification code.')),
        );
      }
      return null;
    }
    return nonce;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final user = ref.read(authServiceProvider).user;
    if (user == null) return;

    setState(() => _isSaving = true);
    try {
      final auth = ref.read(authServiceProvider.notifier);
      final emailChangeRequested =
          _emailController.text.trim().toLowerCase() != user.email.toLowerCase();

      if (_selectedImage != null) {
        await auth.uploadProfilePicture(XFile(_selectedImage!.path));
      }

      final success = await auth.updateProfile(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phoneNumber: _personalPhoneController.text.trim().isEmpty ? null : _personalPhoneController.text.trim(),
        businessName:
            user.isSeller ? _businessNameController.text.trim() : null,
        businessCategory:
          user.isSeller && _selectedCategory != null
            ? SellerService.normalizeCategoryForComparison(
              _selectedCategory!,
            )
            : null,
        businessDescription:
            user.isSeller ? _businessDescriptionController.text.trim() : null,
        website: user.isSeller ? _websiteController.text.trim() : null,
        businessAddress:
            user.isSeller
                ? {
                  'street': _streetController.text.trim(),
                  'city': _cityController.text.trim(),
                  'region': _regionController.text.trim(),
                  'phone': _businessPhoneController.text.trim(),
                }
                : null,
        socialMedia:
            user.isSeller
                ? {
                  'instagram': _instagramController.text.trim(),
                  'facebook': _facebookController.text.trim(),
                  'telegram': _telegramController.text.trim(),
                }
                : null,
        specialties: user.isSeller ? List<String>.from(_specialties) : null,
      );

      if (!mounted) return;
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              emailChangeRequested
                  ? 'Profile updated. Confirm the email-change link sent to your new address.'
                  : 'Profile updated successfully',
            ),
          ),
        );
        context.pop();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to update profile')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to update profile: $e')));
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authServiceProvider);
    final user = authState.user;
    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncFormFromUserIfNeeded();
    });

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                _buildAppBar(context, user.isSeller),
                Expanded(
                  child: Form(
                    key: _formKey,
                    child: ListView(
                      padding: EdgeInsets.symmetric(
                        horizontal: AppDesignSystem.getResponsivePadding(context).left,
                        vertical: 16,
                      ),
                      children: [
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 760),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildProfilePhotoSection(user),
                                const SizedBox(height: 32),
                                _sectionTitle('Basic Information'),
                        _textField(
                          controller: _nameController,
                          label: 'Full Name',
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Name is required';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        _textField(
                          controller: _emailController,
                          label: 'Email',
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Email is required';
                            }
                            if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value.trim())) {
                              return 'Please enter a valid email';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        _textField(
                          controller: _personalPhoneController,
                          label: 'Phone Number',
                          keyboardType: TextInputType.phone,
                        ),

                        if (user.isSeller) ...[
                          const SizedBox(height: 32),
                          _sectionTitle('Seller Profile'),
                          _textField(
                            controller: _businessNameController,
                            label: 'Business Name',
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedCategory,
                            decoration: _inputDecoration('Business Category'),
                            items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                            onChanged: (val) => setState(() => _selectedCategory = val),
                          ),
                          const SizedBox(height: 16),
                          _textField(
                            controller: _businessDescriptionController,
                            label: 'Business Description',
                            maxLines: 3,
                          ),
                          const SizedBox(height: 16),
                          _textField(
                            controller: _websiteController,
                            label: 'Website',
                            keyboardType: TextInputType.url,
                          ),

                          const SizedBox(height: 32),
                          _sectionTitle('Business Address'),
                          _textField(
                            controller: _streetController,
                            label: 'Street',
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: _textField(
                                  controller: _cityController,
                                  label: 'City',
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _textField(
                                  controller: _regionController,
                                  label: 'Region',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _textField(
                            controller: _businessPhoneController,
                            label: 'Business Phone',
                            keyboardType: TextInputType.phone,
                          ),

                          const SizedBox(height: 32),
                          _sectionTitle('Social Media'),
                          _textField(
                            controller: _instagramController,
                            label: 'Instagram',
                          ),
                          const SizedBox(height: 16),
                          _textField(
                            controller: _facebookController,
                            label: 'Facebook',
                          ),
                          const SizedBox(height: 16),
                          _textField(
                            controller: _telegramController,
                            label: 'Telegram',
                          ),

                          const SizedBox(height: 32),
                          _sectionTitle('Specialties'),
                          Row(
                            children: [
                              Expanded(
                                child: _textField(
                                  controller: _specialtyController,
                                  label: 'Add a specialty',
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                onPressed: _addSpecialty,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppDesignSystem.warmGold,
                                  foregroundColor: AppDesignSystem.heading,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                child: const Text('Add'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children:
                                _specialties
                                    .map(
                                      (s) => Chip(
                                        label: Text(s, style: const TextStyle(fontSize: 12)),
                                        backgroundColor: AppDesignSystem.warmGold.withValues(alpha: 0.1),
                                        side: BorderSide(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
                                        deleteIcon: Icon(Icons.close, size: 14, color: AppDesignSystem.heading),
                                        onDeleted:
                                            () => setState(() => _specialties.remove(s)),
                                      ),
                                    )
                                    .toList(),
                          ),
                        ],
                        const SizedBox(height: 48),
                      ],
                    ),
                  ),
                ),
                if (WebLayout.isDesktopWeb(context)) ...[
                  const SizedBox(height: 32),
                  const WebFooter(),
                ],
              ],
            ),
          ),
        ),
              ],
            ),
          ),
          
          if (_isSaving)
            Positioned.fill(
              child: Container(
                color: AppDesignSystem.onSurface.withValues(alpha: 0.16),
                child: Center(child: CircularProgressIndicator(color: AppDesignSystem.primary)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAppBar(BuildContext context, bool isSeller) {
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
              onPressed: () => context.pop(),
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppDesignSystem.heading, size: 20),
            ),
            centerTitle: true,
            title: Text(
              isSeller ? 'EDIT SELLER PROFILE' : 'MY INFO',
              style: AppDesignSystem.titleMedium.copyWith(
                color: AppDesignSystem.heading,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.0,
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: TextButton(
                  onPressed: _isSaving ? null : _save,
                  child: Text(
                    'SAVE',
                    style: TextStyle(
                      color: AppDesignSystem.warmGold,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfilePhotoSection(user) {
    final hasRemotePhoto = (user.photoUrl ?? '').isNotEmpty;
    return Column(
      children: [
        CircleAvatar(
          radius: 48,
          backgroundImage:
              _selectedImage != null
                  ? FileImage(_selectedImage!)
                  : (hasRemotePhoto
                      ? NetworkImage(
                        normalizeImageUrlForDisplay(user.photoUrl!),
                      )
                      : null),
          child:
              _selectedImage == null && !hasRemotePhoto
                  ? const Icon(Icons.person, size: 48)
                  : null,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _isSaving ? null : _pickImage,
              icon: const Icon(Icons.image_outlined),
              label: const Text('Change Photo'),
            ),
            if (hasRemotePhoto || _selectedImage != null)
              OutlinedButton.icon(
                onPressed: _isSaving ? null : _removeProfilePhoto,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Remove'),
              ),
          ],
        ),
      ],
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontWeight: FontWeight.w900,
          fontSize: 12,
          letterSpacing: 1.2,
          color: AppDesignSystem.heading.withValues(alpha: 0.6),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: AppDesignSystem.heading.withValues(alpha: 0.6)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppDesignSystem.warmGold.withValues(alpha: 0.1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppDesignSystem.warmGold),
      ),
      filled: true,
      fillColor: AppDesignSystem.surfaceVariant,
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
      decoration: _inputDecoration(label),
    );
  }
}
