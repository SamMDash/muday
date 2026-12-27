import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/design/muday_glass_surface.dart';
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
              decoration: const InputDecoration(labelText: 'Verification code', hintText: '000000'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.of(dialogContext).pop(controller.text.trim()), child: const Text('Continue')),
        ],
      ),
    );
    controller.dispose();

    if (nonce == null || nonce.length != 6 ||
        nonce.codeUnits.any((digit) => digit < 48 || digit > 57)) {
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
                  ? 'Profile updated. Confirm the email-change links sent to your current and new email addresses.'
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
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncFormFromUserIfNeeded();
    });

    final horizontalPadding =
        AppDesignSystem.getResponsivePadding(context).left.clamp(16.0, 32.0);

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: _buildAppBar(context, user.isSeller),
      body: Form(
        key: _formKey,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(horizontalPadding, 20, horizontalPadding, 28),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildProfilePhotoSection(user),
                    const SizedBox(height: 24),
                    _sectionCard(
                      icon: Icons.person_outline_rounded,
                      title: 'Personal details',
                      subtitle: 'The name and contact information used for your account.',
                      children: [
                        _textField(
                          controller: _nameController,
                          label: 'Full name',
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Please enter your name';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        _textField(
                          controller: _emailController,
                          label: 'Email address',
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Email is required';
                            }
                            if (!RegExp(r'^[^@]+@[^@]+\\.[^@]+').hasMatch(value.trim())) {
                              return 'Enter a valid email address';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        _textField(
                          controller: _personalPhoneController,
                          label: 'Phone number',
                          keyboardType: TextInputType.phone,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Changing your email requires an additional verification step.',
                          style: AppDesignSystem.bodySmall.copyWith(
                            color: AppDesignSystem.onSurfaceSecondary,
                          ),
                        ),
                      ],
                    ),
                    if (user.isSeller) ...[
                      const SizedBox(height: 18),
                      _sectionCard(
                        icon: Icons.storefront_outlined,
                        title: 'Store profile',
                        subtitle: 'Tell customers about your business.',
                        children: [
                          _textField(controller: _businessNameController, label: 'Business name'),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedCategory,
                            decoration: _inputDecoration('Business category'),
                            items: _categories
                                .map((category) => DropdownMenuItem(
                                      value: category,
                                      child: Text(category),
                                    ))
                                .toList(),
                            onChanged: (value) => setState(() => _selectedCategory = value),
                          ),
                          const SizedBox(height: 16),
                          _textField(
                            controller: _businessDescriptionController,
                            label: 'Business description',
                            maxLines: 4,
                          ),
                          const SizedBox(height: 16),
                          _textField(
                            controller: _websiteController,
                            label: 'Website',
                            keyboardType: TextInputType.url,
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      _sectionCard(
                        icon: Icons.location_on_outlined,
                        title: 'Business contact',
                        subtitle: 'Where customers can reach or find your business.',
                        children: [
                          _textField(controller: _streetController, label: 'Street address'),
                          const SizedBox(height: 16),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final city = _textField(controller: _cityController, label: 'City');
                              final region = _textField(controller: _regionController, label: 'Region');
                              if (constraints.maxWidth < 440) {
                                return Column(
                                  children: [city, const SizedBox(height: 16), region],
                                );
                              }
                              return Row(
                                children: [
                                  Expanded(child: city),
                                  const SizedBox(width: 12),
                                  Expanded(child: region),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          _textField(
                            controller: _businessPhoneController,
                            label: 'Business phone',
                            keyboardType: TextInputType.phone,
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      _sectionCard(
                        icon: Icons.link_rounded,
                        title: 'Social links',
                        subtitle: 'Optional links customers can use to connect with your store.',
                        children: [
                          _textField(controller: _instagramController, label: 'Instagram'),
                          const SizedBox(height: 16),
                          _textField(controller: _facebookController, label: 'Facebook'),
                          const SizedBox(height: 16),
                          _textField(controller: _telegramController, label: 'Telegram'),
                        ],
                      ),
                      const SizedBox(height: 18),
                      _sectionCard(
                        icon: Icons.auto_awesome_outlined,
                        title: 'Specialties',
                        subtitle: 'Add the products or services your store is known for.',
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _textField(
                                  controller: _specialtyController,
                                  label: 'Add a specialty',
                                ),
                              ),
                              const SizedBox(width: 10),
                              SizedBox(
                                height: 54,
                                child: FilledButton(
                                  onPressed: _addSpecialty,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppDesignSystem.primary,
                                    foregroundColor: AppDesignSystem.onPrimary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                  ),
                                  child: const Text('Add'),
                                ),
                              ),
                            ],
                          ),
                          if (_specialties.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _specialties
                                  .map((specialty) => InputChip(
                                        label: Text(specialty),
                                        onDeleted: () => setState(
                                          () => _specialties.remove(specialty),
                                        ),
                                        backgroundColor: AppDesignSystem.warmGold.withValues(alpha: 0.12),
                                        side: BorderSide(
                                          color: AppDesignSystem.warmGold.withValues(alpha: 0.22),
                                        ),
                                      ))
                                  .toList(),
                            ),
                          ],
                        ],
                      ),
                    ],
                    const SizedBox(height: 24),
                    Text(
                      'Your information is used to manage your MUDAY account and, for sellers, display your store profile.',
                      textAlign: TextAlign.center,
                      style: AppDesignSystem.bodySmall.copyWith(
                        color: AppDesignSystem.onSurfaceSecondary,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(horizontalPadding, 10, horizontalPadding, 12),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: _isSaving ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppDesignSystem.primary,
                    foregroundColor: AppDesignSystem.onPrimary,
                    disabledBackgroundColor: AppDesignSystem.primary.withValues(alpha: 0.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(17),
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 21,
                          height: 21,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text(
                          'Save changes',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? MudayBrandTokens.champagne.withValues(alpha: 0.13)
            : MudayBrandTokens.antiqueGold.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppDesignSystem.warmGold.withValues(alpha: 0.20),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppDesignSystem.warmGold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: AppDesignSystem.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppDesignSystem.titleSmall.copyWith(
                      color: AppDesignSystem.heading,
                      fontWeight: FontWeight.w800,
                    )),
                    const SizedBox(height: 3),
                    Text(subtitle, style: AppDesignSystem.bodySmall.copyWith(
                      color: AppDesignSystem.onSurfaceSecondary,
                    )),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ...children,
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, bool isSeller) {
    return AppBar(
      backgroundColor: AppDesignSystem.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        onPressed: () => context.pop(),
        icon: Icon(
          Icons.arrow_back_ios_new_rounded,
          color: AppDesignSystem.heading,
          size: 20,
        ),
      ),
      centerTitle: true,
      title: Text(
        isSeller ? 'EDIT STORE PROFILE' : 'PERSONAL INFORMATION',
        style: AppDesignSystem.titleMedium.copyWith(
          color: AppDesignSystem.heading,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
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
        c  Widget _buildProfilePhotoSection(user) {
    final hasRemotePhoto = (user.photoUrl ?? '').trim().isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppDesignSystem.outlineVariant),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppDesignSystem.warmGold, width: 2),
            ),
            child: CircleAvatar(
              radius: 38,
              backgroundColor: AppDesignSystem.surfaceVariant,
              backgroundImage: _selectedImage != null
                  ? FileImage(_selectedImage!)
                  : (hasRemotePhoto
                      ? NetworkImage(normalizeImageUrlForDisplay(user.photoUrl!))
                      : null),
              child: _selectedImage == null && !hasRemotePhoto
                  ? Icon(Icons.person_rounded, size: 38, color: AppDesignSystem.primary)
                  : null,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Profile photo',
                  style: AppDesignSystem.titleSmall.copyWith(
                    color: AppDesignSystem.heading,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Use a clear photo so people can recognize your account.',
                  style: AppDesignSystem.bodySmall.copyWith(
                    color: AppDesignSystem.onSurfaceSecondary,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    TextButton.icon(
                      onPressed: _isSaving ? null : _pickImage,
                      icon: const Icon(Icons.photo_camera_outlined, size: 17),
                      label: const Text('Change'),
                    ),
                    if (hasRemotePhoto || _selectedImage != null)
                      TextButton.icon(
                        onPressed: _isSaving ? null : _removeProfilePhoto,
                        icon: const Icon(Icons.delete_outline_rounded, size: 17),
                        label: const Text('Remove'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppDesignSystem.error,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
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
    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(15),
      borderSide: BorderSide(
        color: AppDesignSystem.outlineVariant.withValues(alpha: 0.85),
      ),
    );
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: AppDesignSystem.onSurfaceSecondary),
      floatingLabelStyle: TextStyle(color: AppDesignSystem.primary),
      border: outline,
      enabledBorder: outline,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: AppDesignSystem.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: AppDesignSystem.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: AppDesignSystem.error, width: 1.5),
      ),
      filled: true,
      fillColor: AppDesignSystem.surface.withValues(alpha: 0.72),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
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
      textCapitalization: keyboardType == TextInputType.emailAddress ||
              keyboardType == TextInputType.url
          ? TextCapitalization.none
          : TextCapitalization.words,
      textInputAction: maxLines > 1 ? TextInputAction.newline : TextInputAction.next,
      validator: validator,
      decoration: _inputDecoration(label),
    );
  }
}
