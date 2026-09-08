import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:device_info_plus/device_info_plus.dart';
import '../../../../core/design/app_design_system.dart';
import '../../../../core/services/security/security_service.dart';
import '../../services/auth_service.dart';
import '../../../../shared/providers/navigation_providers.dart';
import '../../../../shared/services/seller_service.dart';

/// Comprehensive Seller Registration Screen
/// Collects all information needed for seller profile as defined in User model
class SellerRegistrationScreen extends ConsumerStatefulWidget {
  final String? initialEmail;
  final bool isAdminCreated;

  const SellerRegistrationScreen({
    super.key,
    this.initialEmail,
    this.isAdminCreated = false,
  });

  @override
  ConsumerState<SellerRegistrationScreen> createState() =>
      _SellerRegistrationScreenState();
}

class _SellerRegistrationScreenState
    extends ConsumerState<SellerRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  int _currentStep = 0;
  bool _isLoading = false;

  // Step 1: Account Information
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  // Step 2: Business Information
  final _businessNameController = TextEditingController();
  final _businessDescriptionController = TextEditingController();
  String? _selectedBusinessCategory;
  final _businessLicenseController = TextEditingController();
  int? _establishedYear;
  final List<String> _specialties = [];
  final _specialtyController = TextEditingController();

  // Step 3: Business Address & Contact
  final _streetController = TextEditingController();
  final _cityController = TextEditingController();
  String? _selectedRegion;
  final _phoneController = TextEditingController();

  // Step 4: Social Media & Images
  final _instagramController = TextEditingController();
  final _facebookController = TextEditingController();
  final _telegramController = TextEditingController();
  final _websiteController = TextEditingController();
  final List<XFile> _businessImages = [];

  // Step 5: Business Hours (will be shown in review)
  final Map<String, Map<String, String>> _businessHours = {
    'monday': {'open': '09:00', 'close': '18:00'},
    'tuesday': {'open': '09:00', 'close': '18:00'},
    'wednesday': {'open': '09:00', 'close': '18:00'},
    'thursday': {'open': '09:00', 'close': '18:00'},
    'friday': {'open': '09:00', 'close': '18:00'},
    'saturday': {'open': '09:00', 'close': '18:00'},
    'sunday': {'open': 'Closed', 'close': 'Closed'},
  };
  bool _includeBusinessHours = false;

  final List<String> _businessCategories = List<String>.unmodifiable(
    SellerService.supportedCategories,
  );

  final List<String> _ethiopianRegions = [
    'Addis Ababa',
    'Afar',
    'Amhara',
    'Benishangul-Gumuz',
    'Dire Dawa',
    'Gambela',
    'Harari',
    'Oromia',
    'Sidama',
    'Somali',
    'Southern Nations',
    'South West Ethiopia',
    'Tigray',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialEmail != null) {
      _emailController.text = widget.initialEmail!;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _businessNameController.dispose();
    _businessDescriptionController.dispose();
    _businessLicenseController.dispose();
    _specialtyController.dispose();
    _streetController.dispose();
    _cityController.dispose();
    _phoneController.dispose();
    _instagramController.dispose();
    _facebookController.dispose();
    _telegramController.dispose();
    _websiteController.dispose();
    super.dispose();
  }

  Future<void> _submitRegistration() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Final validation
    if (_selectedBusinessCategory == null) {
      _showError("Please select a business category");
      return;
    }

    if (_businessImages.isEmpty) {
      final confirm = await _showConfirmDialog(
        'No Business Images',
        'Adding business images helps build trust with customers. Continue without images?',
      );
      if (confirm != true) return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final authService = ref.read(authServiceProvider.notifier);
      final canMarkAsAdminCreated =
          widget.isAdminCreated &&
          ref.read(authServiceProvider).user?.isAdmin == true;
      final businessImageUrls = <String>[];
      for (final image in _businessImages) {
        businessImageUrls.add(await authService.uploadSellerImage(image));
      }

      // Prepare seller profile data
      final sellerProfileData = {
        'businessName': _businessNameController.text.trim(),
        'businessCategory': _selectedBusinessCategory!,
        'businessDescription': _businessDescriptionController.text.trim(),
        'businessAddress': {
          'street': _streetController.text.trim(),
          'city': _cityController.text.trim(),
          'region': _selectedRegion,
          'phone': _phoneController.text.trim(),
        },
        'businessLicense': _businessLicenseController.text.trim(),
        'establishedYear': _establishedYear,
        'specialties': _specialties,
        'businessImages': businessImageUrls,
        'registrationType':
            canMarkAsAdminCreated ? 'admin-created' : 'self-registered',
        'approvalStatus': canMarkAsAdminCreated ? 'approved' : 'pending',
        'isVerified': canMarkAsAdminCreated,
        'socialMedia': {
          'instagram': _instagramController.text.trim(),
          'facebook': _facebookController.text.trim(),
          'telegram': _telegramController.text.trim(),
        },
        if (_websiteController.text.trim().isNotEmpty)
          'website': _websiteController.text.trim(),
        if (_includeBusinessHours) 'businessHours': _businessHours,
      };

      final (success, needsEmailConfirmation) = await authService
          .registerSeller(
            name: _nameController.text.trim(),
            email: _emailController.text.trim(),
            password: _passwordController.text,
            sellerProfile: sellerProfileData,
          );

      if (success && mounted) {
        // First, stop loading
        setState(() {
          _isLoading = false;
        });
        if (needsEmailConfirmation) {
          // Show dialog after the frame completes
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (context) => AlertDialog(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    title: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppDesignSystem.primary
                                .withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.email_outlined,
                            color: AppDesignSystem.primary,
                            size: 28),
                        ),
                        const SizedBox(width: 16),
                        Text(
                          'Check Your Email',
                          style: TextStyle(
                            color: AppDesignSystem.onBackground,
                            fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'We\'ve sent a confirmation email to:',
                          style: TextStyle(
                            color: AppDesignSystem.onBackground
                                .withValues(alpha: 0.8)),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 8,
                            horizontal: 16),
                          decoration: BoxDecoration(
                            color: AppDesignSystem.primary
                                .withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12)),
                          child: Text(
                            _emailController.text.trim(),
                            style: TextStyle(
                              color: AppDesignSystem.onBackground,
                              fontWeight: FontWeight.w600),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Please click the link in the email to verify your MUDAY seller account. If you don\'t see it in your inbox, be sure to check your spam or junk folder.',
                          style: TextStyle(
                            color: AppDesignSystem.onBackground
                                .withValues(alpha: 0.75),
                            height: 1.5),
                        ),
                      ],
                    ),
                    actions: [
                      FilledButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          context.goNamed('login');
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppDesignSystem.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 14),
                        ),
                        child: const Text(
                          'Got it',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 16),
                        ),
                      ),
                    ],
                  ),
              );
            }
          });
        } else {
          // Invalidate the top sellers provider to refresh the shop by brand section
          ref.invalidate(topSellersProvider);

          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Registration successful! Welcome to MUDAY Marketplace',
              ),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 3),
            ),
          );

          // Navigate to home or dashboard
          GoRouter.of(context).goNamed('home');
        }
      } else if (mounted) {
        final error = ref.read(authServiceProvider).errorMessage;
        _showError(error ?? 'Registration failed. Please try again.');
      }
    } catch (e) {
      if (mounted) {
        _showError('An error occurred: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<bool?> _showConfirmDialog(String title, String message) {
    return showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: AppDesignSystem.primary,
                ),
                child: const Text('Continue'),
              ),
            ],
          ),
    );
  }

  void _nextStep() {
    if (_currentStep < 4) {
      if (_validateCurrentStep()) {
        setState(() {
          _currentStep++;
        });
      }
    } else {
      _submitRegistration();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
      });
    }
  }

  bool _validateCurrentStep() {
    switch (_currentStep) {
      case 0: // Account Information
        if (_nameController.text.trim().isEmpty) {
          _showError('Please enter your full name');
          return false;
        }
        final emailError = SecurityService.validateEmail(_emailController.text);
        if (emailError != null) {
          _showError(emailError);
          return false;
        }

        final passwordError = SecurityService.validatePassword(
          _passwordController.text,
        );
        if (passwordError != null) {
          _showError(passwordError);
          return false;
        }

        if (_passwordController.text != _confirmPasswordController.text) {
          _showError('Passwords do not match');
          return false;
        }
        return true;

      case 1: // Business Information
        if (_businessNameController.text.trim().isEmpty) {
          _showError('Please enter your business name');
          return false;
        }
        if (_selectedBusinessCategory == null) {
          _showError('Please select a business category');
          return false;
        }
        if (_businessDescriptionController.text.trim().isEmpty) {
          _showError('Please provide a business description');
          return false;
        }
        return true;

      case 2: // Address & Contact
        if (_cityController.text.trim().isEmpty) {
          _showError('Please enter your city');
          return false;
        }
        if (_phoneController.text.trim().isEmpty) {
          _showError('Please enter your phone number');
          return false;
        }
        return true;

      default:
        return true;
    }
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(email);
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppDesignSystem.error),
    );
  }

  void _addSpecialty() {
    if (_specialtyController.text.trim().isNotEmpty) {
      setState(() {
        _specialties.add(_specialtyController.text.trim());
        _specialtyController.clear();
      });
    }
  }

  void _removeSpecialty(int index) {
    setState(() {
      _specialties.removeAt(index);
    });
  }

  Future<void> _pickBusinessImages() async {
    try {
      final hasPermission = await _ensureImagePermissions();
      if (!hasPermission) return;
      if (!mounted) return;

      final ImagePicker picker = ImagePicker();

      // Show options for camera or gallery
      final source = await showDialog<ImageSource>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Select Image Source'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.photo_library),
                  title: const Text('Gallery'),
                  onTap:
                      () =>
                          Navigator.of(dialogContext).pop(ImageSource.gallery),
                ),
                ListTile(
                  leading: const Icon(Icons.camera_alt),
                  title: const Text('Camera'),
                  onTap:
                      () => Navigator.of(dialogContext).pop(ImageSource.camera),
                ),
              ],
            ),
          );
        },
      );

      if (source == null) return;

      List<XFile> images = [];

      if (source == ImageSource.gallery) {
        // Multiple images from gallery
        images = await picker.pickMultiImage(
          maxWidth: 1920,
          maxHeight: 1920,
          imageQuality: 85,
        );
      } else {
        // Single image from camera
        final XFile? image = await picker.pickImage(
          source: ImageSource.camera,
          maxWidth: 1920,
          maxHeight: 1920,
          imageQuality: 85,
        );
        if (image != null) {
          images = [image];
        }
      }

      if (images.isNotEmpty) {
        setState(() {
          _businessImages.addAll(images);
          if (_businessImages.length > 6) {
            _businessImages.removeRange(6, _businessImages.length);
            _showError('Maximum 6 images allowed');
          }
        });
      }
    } on PlatformException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Permission denied: ${e.message ?? "Please enable camera and storage permissions in app settings"}',
            ),
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: 'Settings',
              onPressed: () => openAppSettings(),
            ),
          ),
        );
      }
    } catch (e) {
      _showError('Failed to pick images: ${e.toString()}');
    }
  }

  Future<bool> _ensureImagePermissions() async {
    // On web, permissions are handled by the browser automatically
    try {
      if (!Platform.isAndroid && !Platform.isIOS) {
        // Web or other platforms - no permission handling needed
        return true;
      }
    } catch (_) {
      // If Platform check fails (e.g., on web), just return true
      return true;
    }

    if (!mounted) return false;

    // Camera permission (mobile only)
    final cameraStatus = await Permission.camera.status;
    if (!cameraStatus.isGranted) {
      final res = await Permission.camera.request();
      if (!res.isGranted) {
        // If permanently denied, prompt user to open settings
        if (res.isPermanentlyDenied) {
          if (!mounted || !context.mounted) return false;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                'Camera permission is permanently denied. Please enable it in app settings.',
              ),
              duration: const Duration(seconds: 5),
              action: SnackBarAction(
                label: 'Settings',
                onPressed: () => openAppSettings(),
              ),
            ),
          );
          return false;
        }
        return false;
      }
    }

    // For iOS and Android, choose the best permission for photos access.
    if (Platform.isIOS) {
      final photosStatus = await Permission.photos.status;
      if (!photosStatus.isGranted) {
        final res = await Permission.photos.request();
        if (!res.isGranted) {
          if (res.isPermanentlyDenied) {
            if (!mounted || !context.mounted) return false;

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text(
                  'Photo access is permanently denied. Please enable it in app settings.',
                ),
                duration: const Duration(seconds: 5),
                action: SnackBarAction(
                  label: 'Settings',
                  onPressed: () => openAppSettings(),
                ),
              ),
            );
          }
          return false;
        }
      }
    } else if (Platform.isAndroid) {
      // Determine Android SDK level and request READ_MEDIA_IMAGES (via Permission.photos)
      // on Android 13+ (SDK 33+) or fall back to storage on older versions.
      try {
        final deviceInfo = DeviceInfoPlugin();
        final androidInfo = await deviceInfo.androidInfo;
        final sdkInt = androidInfo.version.sdkInt;

        if (sdkInt >= 33) {
          // Android 13+: prefer READ_MEDIA_IMAGES (mapped to Permission.photos)
          final photosStatus = await Permission.photos.status;
          if (!photosStatus.isGranted) {
            final res = await Permission.photos.request();
            if (!res.isGranted) {
              if (res.isPermanentlyDenied) {
                if (!mounted || !context.mounted) return false;

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text(
                      'Photo access is permanently denied. Please enable it in app settings.',
                    ),
                    duration: const Duration(seconds: 5),
                    action: SnackBarAction(
                      label: 'Settings',
                      onPressed: () => openAppSettings(),
                    ),
                  ),
                );
              }
              return false;
            }
          }
        } else {
          final storageStatus = await Permission.storage.status;
          if (!storageStatus.isGranted) {
            final res = await Permission.storage.request();
            if (!res.isGranted) {
              if (res.isPermanentlyDenied) {
                if (!mounted || !context.mounted) return false;

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text(
                      'Storage permission is permanently denied. Please enable it in app settings.',
                    ),
                    duration: const Duration(seconds: 5),
                    action: SnackBarAction(
                      label: 'Settings',
                      onPressed: () => openAppSettings(),
                    ),
                  ),
                );
              }
              return false;
            }
          }
        }
      } catch (_) {
        // If device info fails, fallback to requesting photos then storage as needed
        final photosStatus = await Permission.photos.status;
        if (!photosStatus.isGranted) {
          final res = await Permission.photos.request();
          if (!res.isGranted) {
            if (res.isPermanentlyDenied) {
              if (!mounted || !context.mounted) return false;

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text(
                    'Photo access is permanently denied. Please enable it in app settings.',
                  ),
                  duration: const Duration(seconds: 5),
                  action: SnackBarAction(
                    label: 'Settings',
                    onPressed: () => openAppSettings(),
                  ),
                ),
              );
              return false;
            }

            // Try storage permission as fallback
            final storageStatus = await Permission.storage.status;
            if (!storageStatus.isGranted) {
              final res2 = await Permission.storage.request();
              if (!res2.isGranted) {
                if (res2.isPermanentlyDenied) {
                  if (!mounted || !context.mounted) return false;

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text(
                        'Storage permission is permanently denied. Please enable it in app settings.',
                      ),
                      duration: const Duration(seconds: 5),
                      action: SnackBarAction(
                        label: 'Settings',
                        onPressed: () => openAppSettings(),
                      ),
                    ),
                  );
                }
                return false;
              }
            }
          }
        }
      }
    }

    return true;
  }

  void _removeBusinessImage(int index) {
    setState(() {
      _businessImages.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: AppDesignSystem.background,
        elevation: 0,
        title: Text('Become a Seller', style: AppDesignSystem.headlineSmall),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: AppDesignSystem.onBackground),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Progress Indicator
            _buildProgressIndicator(),

            // Form Content
            Expanded(
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.all(AppDesignSystem.spaceLG),
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: _buildStepContent(),
                ),
              ),
            ),

            // Navigation Buttons
            _buildNavigationButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return Container(
      padding: EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        border: Border(
          bottom: BorderSide(
            color: AppDesignSystem.outline.withValues(alpha: 0.2),
          ),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: List.generate(5, (index) {
              final isActive = index == _currentStep;
              final isCompleted = index < _currentStep;

              return Expanded(
                child: Container(
                  height: 4,
                  margin: EdgeInsets.symmetric(
                    horizontal: AppDesignSystem.spaceXS,
                  ),
                  decoration: BoxDecoration(
                    color:
                        isCompleted || isActive
                            ? AppDesignSystem.primary
                            : AppDesignSystem.outline.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              );
            }),
          ),
          SizedBox(height: AppDesignSystem.spaceSM),
          Text(_getStepTitle(_currentStep), style: AppDesignSystem.titleMedium),
          Text(
            'Step ${_currentStep + 1} of 5',
            style: AppDesignSystem.bodySmall.copyWith(
              color: AppDesignSystem.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  String _getStepTitle(int step) {
    switch (step) {
      case 0:
        return 'Account Information';
      case 1:
        return 'Business Information';
      case 2:
        return 'Address & Contact';
      case 3:
        return 'Social Media & Images';
      case 4:
        return 'Review & Submit';
      default:
        return '';
    }
  }

  Widget _buildStepContent() {
    switch (_currentStep) {
      case 0:
        return _buildAccountInfoStep();
      case 1:
        return _buildBusinessInfoStep();
      case 2:
        return _buildAddressContactStep();
      case 3:
        return _buildSocialMediaImagesStep();
      case 4:
        return _buildReviewStep();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildAccountInfoStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Create Your Account', style: AppDesignSystem.headlineSmall),
        SizedBox(height: AppDesignSystem.spaceSM),
        Text(
          'This information will be used to log in to your seller account.',
          style: AppDesignSystem.bodyMedium.copyWith(
            color: AppDesignSystem.onSurfaceVariant,
          ),
        ),
        SizedBox(height: AppDesignSystem.spaceLG),

        // Full Name
        TextFormField(
          controller: _nameController,
          decoration: InputDecoration(
            labelText: 'Full Name',
            hintText: 'Enter your full name',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDesignSystem.space2),
            ),
            prefixIcon: const Icon(Icons.person_outline),
          ),
          textInputAction: TextInputAction.next,
        ),
        SizedBox(height: AppDesignSystem.spaceMD),

        // Email
        TextFormField(
          controller: _emailController,
          decoration: InputDecoration(
            labelText: 'Email Address',
            hintText: 'your.email@example.com',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDesignSystem.space2),
            ),
            prefixIcon: const Icon(Icons.email_outlined),
          ),
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          validator: (value) => SecurityService.validateEmail(value),
        ),
        SizedBox(height: AppDesignSystem.spaceMD),

        // Password
        TextFormField(
          controller: _passwordController,
          decoration: InputDecoration(
            labelText: 'Password',
            hintText: 'At least 6 characters',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDesignSystem.space2),
            ),
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword ? Icons.visibility_off : Icons.visibility,
              ),
              onPressed:
                  () => setState(() => _obscurePassword = !_obscurePassword),
            ),
          ),
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.next,
          validator: (value) => SecurityService.validatePassword(value),
        ),
        SizedBox(height: AppDesignSystem.spaceMD),

        // Confirm Password
        TextFormField(
          controller: _confirmPasswordController,
          decoration: InputDecoration(
            labelText: 'Confirm Password',
            hintText: 'Re-enter your password',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDesignSystem.space2),
            ),
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              icon: Icon(
                _obscureConfirmPassword
                    ? Icons.visibility_off
                    : Icons.visibility,
              ),
              onPressed:
                  () => setState(
                    () => _obscureConfirmPassword = !_obscureConfirmPassword,
                  ),
            ),
          ),
          obscureText: _obscureConfirmPassword,
          textInputAction: TextInputAction.done,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please confirm your password';
            }
            if (value != _passwordController.text) {
              return 'Passwords do not match';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildBusinessInfoStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tell Us About Your Business',
          style: AppDesignSystem.headlineSmall,
        ),
        SizedBox(height: AppDesignSystem.spaceSM),
        Text(
          'This information will be displayed to customers on your seller profile.',
          style: AppDesignSystem.bodyMedium.copyWith(
            color: AppDesignSystem.onSurfaceVariant,
          ),
        ),
        SizedBox(height: AppDesignSystem.spaceLG),

        // Business Name
        TextFormField(
          controller: _businessNameController,
          decoration: InputDecoration(
            labelText: 'Business Name *',
            hintText: 'e.g., Dalga Leather Works',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDesignSystem.space2),
            ),
            prefixIcon: const Icon(Icons.store_outlined),
          ),
          textInputAction: TextInputAction.next,
        ),
        SizedBox(height: AppDesignSystem.spaceMD),

        // Business Category
        DropdownButtonFormField<String>(
          initialValue: _selectedBusinessCategory,
          decoration: InputDecoration(
            labelText: 'Business Category *',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDesignSystem.space2),
            ),
            prefixIcon: const Icon(Icons.category_outlined),
          ),
          items:
              _businessCategories.map((category) {
                return DropdownMenuItem(value: category, child: Text(category));
              }).toList(),
          onChanged: (value) {
            setState(() {
              _selectedBusinessCategory = value;
            });
          },
        ),
        SizedBox(height: AppDesignSystem.spaceMD),

        // Business Description
        TextFormField(
          controller: _businessDescriptionController,
          decoration: InputDecoration(
            labelText: 'Business Description *',
            hintText:
                'Tell customers about your business, products, and what makes you unique',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDesignSystem.space2),
            ),
            alignLabelWithHint: true,
          ),
          maxLines: 4,
          textInputAction: TextInputAction.newline,
        ),
        SizedBox(height: AppDesignSystem.spaceMD),

        // Business License (Optional)
        TextFormField(
          controller: _businessLicenseController,
          decoration: InputDecoration(
            labelText: 'Business License Number (Optional)',
            hintText: 'If you have a registered business',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDesignSystem.space2),
            ),
            prefixIcon: const Icon(Icons.badge_outlined),
          ),
          textInputAction: TextInputAction.next,
        ),
        SizedBox(height: AppDesignSystem.spaceMD),

        // Established Year
        TextFormField(
          decoration: InputDecoration(
            labelText: 'Year Established (Optional)',
            hintText: 'e.g., 2020',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDesignSystem.space2),
            ),
            prefixIcon: const Icon(Icons.calendar_today_outlined),
          ),
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(4),
          ],
          onChanged: (value) {
            if (value.isNotEmpty) {
              _establishedYear = int.tryParse(value);
            } else {
              _establishedYear = null;
            }
          },
        ),
        SizedBox(height: AppDesignSystem.spaceMD),

        // Specialties
        Text('Specialties', style: AppDesignSystem.titleMedium),
        SizedBox(height: AppDesignSystem.spaceSM),
        Text(
          'What products or services do you specialize in? (e.g., "Handwoven Kemis", "Custom Leather Bags")',
          style: AppDesignSystem.bodySmall.copyWith(
            color: AppDesignSystem.onSurfaceVariant,
          ),
        ),
        SizedBox(height: AppDesignSystem.spaceSM),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _specialtyController,
                decoration: InputDecoration(
                  hintText: 'Add a specialty',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppDesignSystem.space2),
                  ),
                ),
                onFieldSubmitted: (_) => _addSpecialty(),
              ),
            ),
            SizedBox(width: AppDesignSystem.spaceSM),
            FilledButton.icon(
              onPressed: _addSpecialty,
              icon: const Icon(Icons.add),
              label: const Text('Add'),
              style: FilledButton.styleFrom(
                backgroundColor: AppDesignSystem.primary,
              ),
            ),
          ],
        ),
        if (_specialties.isNotEmpty) ...[
          SizedBox(height: AppDesignSystem.spaceSM),
          Wrap(
            spacing: AppDesignSystem.spaceSM,
            runSpacing: AppDesignSystem.spaceSM,
            children: List.generate(_specialties.length, (index) {
              return Chip(
                label: Text(_specialties[index]),
                onDeleted: () => _removeSpecialty(index),
                deleteIcon: const Icon(Icons.close, size: 18),
              );
            }),
          ),
        ],
      ],
    );
  }

  Widget _buildAddressContactStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Business Address & Contact',
          style: AppDesignSystem.headlineSmall,
        ),
        SizedBox(height: AppDesignSystem.spaceSM),
        Text(
          'This helps customers find and contact you.',
          style: AppDesignSystem.bodyMedium.copyWith(
            color: AppDesignSystem.onSurfaceVariant,
          ),
        ),
        SizedBox(height: AppDesignSystem.spaceLG),

        // Street Address
        TextFormField(
          controller: _streetController,
          decoration: InputDecoration(
            labelText: 'Street Address (Optional)',
            hintText: 'e.g., Bole Road, Near Atlas Hotel',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDesignSystem.space2),
            ),
            prefixIcon: const Icon(Icons.location_on_outlined),
          ),
          textInputAction: TextInputAction.next,
        ),
        SizedBox(height: AppDesignSystem.spaceMD),

        // City
        TextFormField(
          controller: _cityController,
          decoration: InputDecoration(
            labelText: 'City *',
            hintText: 'e.g., Addis Ababa',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDesignSystem.space2),
            ),
            prefixIcon: const Icon(Icons.location_city_outlined),
          ),
          textInputAction: TextInputAction.next,
        ),
        SizedBox(height: AppDesignSystem.spaceMD),

        // Region
        DropdownButtonFormField<String>(
          initialValue: _selectedRegion,
          decoration: InputDecoration(
            labelText: 'Region (Optional)',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDesignSystem.space2),
            ),
            prefixIcon: const Icon(Icons.map_outlined),
          ),
          items:
              _ethiopianRegions.map((region) {
                return DropdownMenuItem(value: region, child: Text(region));
              }).toList(),
          onChanged: (value) {
            setState(() {
              _selectedRegion = value;
            });
          },
        ),
        SizedBox(height: AppDesignSystem.spaceMD),

        // Phone Number
        TextFormField(
          controller: _phoneController,
          decoration: InputDecoration(
            labelText: 'Phone Number *',
            hintText: '+251 911 234 567',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDesignSystem.space2),
            ),
            prefixIcon: const Icon(Icons.phone_outlined),
          ),
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
        ),
      ],
    );
  }

  Widget _buildSocialMediaImagesStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Social Media & Business Photos',
          style: AppDesignSystem.headlineSmall,
        ),
        SizedBox(height: AppDesignSystem.spaceSM),
        Text(
          'Connect your social media and add photos to build trust with customers.',
          style: AppDesignSystem.bodyMedium.copyWith(
            color: AppDesignSystem.onSurfaceVariant,
          ),
        ),
        SizedBox(height: AppDesignSystem.spaceLG),

        // Social Media Section
        Text(
          'Social Media Links (Optional)',
          style: AppDesignSystem.titleMedium,
        ),
        SizedBox(height: AppDesignSystem.spaceMD),

        TextFormField(
          controller: _instagramController,
          decoration: InputDecoration(
            labelText: 'Instagram',
            hintText: '@yourbusiness',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDesignSystem.space2),
            ),
            prefixIcon: const Icon(Icons.camera_alt_outlined),
          ),
          textInputAction: TextInputAction.next,
        ),
        SizedBox(height: AppDesignSystem.spaceMD),

        TextFormField(
          controller: _facebookController,
          decoration: InputDecoration(
            labelText: 'Facebook',
            hintText: 'facebook.com/yourbusiness',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDesignSystem.space2),
            ),
            prefixIcon: const Icon(Icons.facebook_outlined),
          ),
          textInputAction: TextInputAction.next,
        ),
        SizedBox(height: AppDesignSystem.spaceMD),

        TextFormField(
          controller: _telegramController,
          decoration: InputDecoration(
            labelText: 'Telegram',
            hintText: '@yourbusiness',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDesignSystem.space2),
            ),
            prefixIcon: const Icon(Icons.send_outlined),
          ),
          textInputAction: TextInputAction.next,
        ),
        SizedBox(height: AppDesignSystem.spaceMD),

        TextFormField(
          controller: _websiteController,
          decoration: InputDecoration(
            labelText: 'Website',
            hintText: 'www.yourbusiness.com',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDesignSystem.space2),
            ),
            prefixIcon: const Icon(Icons.language_outlined),
          ),
          keyboardType: TextInputType.url,
          textInputAction: TextInputAction.done,
        ),

        SizedBox(height: AppDesignSystem.spaceLG),
        Divider(color: AppDesignSystem.outline.withValues(alpha: 0.2)),
        SizedBox(height: AppDesignSystem.spaceLG),

        // Business Images Section
        Text('Business Photos', style: AppDesignSystem.titleMedium),
        SizedBox(height: AppDesignSystem.spaceSM),
        Text(
          'Add photos of your shop, workshop, or products (up to 6 images)',
          style: AppDesignSystem.bodySmall.copyWith(
            color: AppDesignSystem.onSurfaceVariant,
          ),
        ),
        SizedBox(height: AppDesignSystem.spaceMD),

        // Image Upload Button
        OutlinedButton.icon(
          onPressed: _pickBusinessImages,
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: const Text('Add Business Photos'),
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.all(AppDesignSystem.spaceMD),
            side: BorderSide(color: AppDesignSystem.primary),
          ),
        ),

        if (_businessImages.isNotEmpty) ...[
          SizedBox(height: AppDesignSystem.spaceMD),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: AppDesignSystem.spaceSM,
              mainAxisSpacing: AppDesignSystem.spaceSM,
            ),
            itemCount: _businessImages.length,
            itemBuilder: (context, index) {
              return Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppDesignSystem.space2),
                    child: FutureBuilder<Uint8List>(
                      future: _businessImages[index].readAsBytes(),
                      builder: (context, snapshot) {
                        if (snapshot.hasData) {
                          return Image.memory(
                            snapshot.data!,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                          );
                        } else if (snapshot.hasError) {
                          return Container(
                            color: AppDesignSystem.surfaceVariant,
                            child: Icon(
                              Icons.error_outline,
                              color: AppDesignSystem.error,
                            ),
                          );
                        } else {
                          return Container(
                            color: AppDesignSystem.surfaceVariant,
                            child: Center(
                              child: CircularProgressIndicator(
                                color: AppDesignSystem.primary,
                                strokeWidth: 2,
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: InkWell(
                      onTap: () => _removeBusinessImage(index),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildReviewStep() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Text('Review Your Information', style: AppDesignSystem.headlineSmall),
          SizedBox(height: AppDesignSystem.spaceSM),
          Text(
            'Please review all details before completing registration.',
            style: AppDesignSystem.bodyMedium.copyWith(
              color: AppDesignSystem.onSurfaceVariant,
            ),
          ),
          SizedBox(height: AppDesignSystem.spaceLG),

          // Business Images Gallery
          if (_businessImages.isNotEmpty) ...[
            _buildReviewSection(
              title: 'Business Images',
              icon: Icons.photo_library,
              child: SizedBox(
                height: 120,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _businessImages.length,
                  itemBuilder: (context, index) {
                    return Container(
                      width: 120,
                      margin: EdgeInsets.only(
                        right:
                            index < _businessImages.length - 1
                                ? AppDesignSystem.spaceSM
                                : 0,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(
                          AppDesignSystem.space2,
                        ),
                        border: Border.all(
                          color: AppDesignSystem.outline.withValues(alpha: 0.2),
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          AppDesignSystem.space2,
                        ),
                        child: FutureBuilder<Uint8List>(
                          future: _businessImages[index].readAsBytes(),
                          builder: (context, snapshot) {
                            if (snapshot.hasData) {
                              return Image.memory(
                                snapshot.data!,
                                fit: BoxFit.cover,
                              );
                            } else if (snapshot.hasError) {
                              return Container(
                                color: AppDesignSystem.surfaceVariant,
                                child: Icon(
                                  Icons.error_outline,
                                  color: AppDesignSystem.error,
                                ),
                              );
                            } else {
                              return Container(
                                color: AppDesignSystem.surfaceVariant,
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: AppDesignSystem.primary,
                                    strokeWidth: 2,
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            SizedBox(height: AppDesignSystem.spaceLG),
          ],

          // Account Information
          _buildReviewSection(
            title: 'Account Information',
            icon: Icons.person_outline,
            child: Column(
              children: [
                _buildReviewItem('Full Name', _nameController.text.trim()),
                _buildReviewItem('Email', _emailController.text.trim()),
              ],
            ),
          ),
          SizedBox(height: AppDesignSystem.spaceLG),

          // Business Information
          _buildReviewSection(
            title: 'Business Information',
            icon: Icons.store_outlined,
            child: Column(
              children: [
                _buildReviewItem(
                  'Business Name',
                  _businessNameController.text.trim(),
                ),
                _buildReviewItem(
                  'Category',
                  _selectedBusinessCategory ?? 'N/A',
                ),
                if (_businessLicenseController.text.trim().isNotEmpty)
                  _buildReviewItem(
                    'License Number',
                    _businessLicenseController.text.trim(),
                  ),
                if (_establishedYear != null)
                  _buildReviewItem('Established', _establishedYear.toString()),
                if (_specialties.isNotEmpty)
                  _buildReviewItem('Specialties', _specialties.join(', ')),
                if (_businessDescriptionController.text.trim().isNotEmpty)
                  _buildReviewItem(
                    'Description',
                    _businessDescriptionController.text.trim(),
                    isMultiline: true,
                  ),
              ],
            ),
          ),
          SizedBox(height: AppDesignSystem.spaceLG),

          // Contact & Address
          _buildReviewSection(
            title: 'Contact & Address',
            icon: Icons.location_on_outlined,
            child: Column(
              children: [
                _buildReviewItem('Phone', _phoneController.text.trim()),
                if (_streetController.text.trim().isNotEmpty)
                  _buildReviewItem('Street', _streetController.text.trim()),
                _buildReviewItem('City', _cityController.text.trim()),
                if (_selectedRegion != null)
                  _buildReviewItem('Region', _selectedRegion!),
              ],
            ),
          ),
          SizedBox(height: AppDesignSystem.spaceLG),

          // Social Media & Website
          if (_instagramController.text.trim().isNotEmpty ||
              _facebookController.text.trim().isNotEmpty ||
              _telegramController.text.trim().isNotEmpty ||
              _websiteController.text.trim().isNotEmpty) ...[
            _buildReviewSection(
              title: 'Social Media & Website',
              icon: Icons.share_outlined,
              child: Column(
                children: [
                  if (_instagramController.text.trim().isNotEmpty)
                    _buildReviewItem(
                      'Instagram',
                      _instagramController.text.trim(),
                      icon: Icons.photo_camera,
                    ),
                  if (_facebookController.text.trim().isNotEmpty)
                    _buildReviewItem(
                      'Facebook',
                      _facebookController.text.trim(),
                      icon: Icons.facebook,
                    ),
                  if (_telegramController.text.trim().isNotEmpty)
                    _buildReviewItem(
                      'Telegram',
                      _telegramController.text.trim(),
                      icon: Icons.send,
                    ),
                  if (_websiteController.text.trim().isNotEmpty)
                    _buildReviewItem(
                      'Website',
                      _websiteController.text.trim(),
                      icon: Icons.language,
                    ),
                ],
              ),
            ),
            SizedBox(height: AppDesignSystem.spaceLG),
          ],

          // Business Hours Section (Editable in Review)
          _buildReviewSection(
            title: 'Business Hours',
            icon: Icons.access_time,
            child: Column(
              children: [
                SwitchListTile(
                  title: Text(
                    'Include Business Hours',
                    style: AppDesignSystem.bodyMedium,
                  ),
                  subtitle: Text(
                    'Let customers know when you\'re available',
                    style: AppDesignSystem.bodySmall.copyWith(
                      color: AppDesignSystem.onSurfaceVariant,
                    ),
                  ),
                  value: _includeBusinessHours,
                  contentPadding: EdgeInsets.zero,
                  onChanged: (value) {
                    setState(() {
                      _includeBusinessHours = value;
                    });
                  },
                ),
                if (_includeBusinessHours) ...[
                  SizedBox(height: AppDesignSystem.spaceSM),
                  Divider(
                    color: AppDesignSystem.outline.withValues(alpha: 0.2),
                  ),
                  SizedBox(height: AppDesignSystem.spaceSM),
                  ..._businessHours.keys.map((day) {
                    return Padding(
                      padding: EdgeInsets.only(bottom: AppDesignSystem.spaceSM),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 90,
                            child: Text(
                              day.substring(0, 1).toUpperCase() +
                                  day.substring(1),
                              style: AppDesignSystem.titleSmall,
                            ),
                          ),
                          Expanded(
                            child: Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    initialValue: _businessHours[day]!['open'],
                                    decoration: InputDecoration(
                                      labelText: 'Open',
                                      isDense: true,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(
                                          AppDesignSystem.space1,
                                        ),
                                      ),
                                    ),
                                    style: AppDesignSystem.bodySmall,
                                    onChanged: (value) {
                                      _businessHours[day]!['open'] = value;
                                    },
                                  ),
                                ),
                                SizedBox(width: AppDesignSystem.spaceSM),
                                Expanded(
                                  child: TextFormField(
                                    initialValue: _businessHours[day]!['close'],
                                    decoration: InputDecoration(
                                      labelText: 'Close',
                                      isDense: true,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(
                                          AppDesignSystem.space1,
                                        ),
                                      ),
                                    ),
                                    style: AppDesignSystem.bodySmall,
                                    onChanged: (value) {
                                      _businessHours[day]!['close'] = value;
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  SizedBox(height: AppDesignSystem.spaceSM),
                  Container(
                    padding: EdgeInsets.all(AppDesignSystem.spaceSM),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.info.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(
                        AppDesignSystem.space1,
                      ),
                      border: Border.all(
                        color: AppDesignSystem.info.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 16,
                          color: AppDesignSystem.info,
                        ),
                        SizedBox(width: AppDesignSystem.spaceSM),
                        Expanded(
                          child: Text(
                            'Use 24-hour format (e.g., 09:00) or write "Closed" for days off',
                            style: AppDesignSystem.bodySmall.copyWith(
                              color: AppDesignSystem.info,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: AppDesignSystem.spaceLG),

          // Success Message
          Container(
            padding: EdgeInsets.all(AppDesignSystem.spaceMD),
            decoration: BoxDecoration(
              color: AppDesignSystem.success.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppDesignSystem.space2),
              border: Border.all(
                color: AppDesignSystem.success.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle_outline,
                  color: AppDesignSystem.success,
                ),
                SizedBox(width: AppDesignSystem.spaceSM),
                Expanded(
                  child: Text(
                    'Everything looks good! Click "Complete Registration" to join the MUDAY marketplace.',
                    style: AppDesignSystem.bodySmall.copyWith(
                      color: AppDesignSystem.success,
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

  Widget _buildReviewSection({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(AppDesignSystem.space3),
        border: Border.all(
          color: AppDesignSystem.outline.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(AppDesignSystem.spaceMD),
            decoration: BoxDecoration(
              color: AppDesignSystem.surfaceVariant.withValues(alpha: 0.5),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(AppDesignSystem.space3),
                topRight: Radius.circular(AppDesignSystem.space3),
              ),
            ),
            child: Row(
              children: [
                Icon(icon, size: 20, color: AppDesignSystem.primary),
                SizedBox(width: AppDesignSystem.spaceSM),
                Text(
                  title,
                  style: AppDesignSystem.titleMedium.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.all(AppDesignSystem.spaceMD),
            child: child,
          ),
        ],
      ),
    );
  }

  Widget _buildReviewItem(
    String label,
    String value, {
    bool isMultiline = false,
    IconData? icon,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: AppDesignSystem.spaceSM),
      child: Row(
        crossAxisAlignment:
            isMultiline ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: AppDesignSystem.onSurfaceVariant),
            SizedBox(width: AppDesignSystem.spaceSM),
          ],
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: AppDesignSystem.bodySmall.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppDesignSystem.bodyMedium,
              maxLines: isMultiline ? null : 1,
              overflow: isMultiline ? null : TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationButtons() {
    return Container(
      padding: EdgeInsets.all(AppDesignSystem.spaceMD),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        border: Border(
          top: BorderSide(
            color: AppDesignSystem.outline.withValues(alpha: 0.2),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            if (_currentStep > 0)
              Expanded(
                child: OutlinedButton(
                  onPressed: _isLoading ? null : _previousStep,
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.all(AppDesignSystem.spaceMD),
                  ),
                  child: const Text('Back'),
                ),
              ),
            if (_currentStep > 0) SizedBox(width: AppDesignSystem.spaceMD),
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: _isLoading ? null : _nextStep,
                style: FilledButton.styleFrom(
                  backgroundColor: AppDesignSystem.primary,
                  padding: EdgeInsets.all(AppDesignSystem.spaceMD),
                ),
                child:
                    _isLoading
                        ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                        : Text(
                          _currentStep == 4 ? 'Complete Registration' : 'Next',
                        ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
