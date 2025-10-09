import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/design/app_design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io' show Platform;
import 'package:device_info_plus/device_info_plus.dart';
import '../../presentation/providers/product_management_provider.dart';
import '../../presentation/providers/attribute_provider.dart';
import '../../services/product_management_service.dart';
import '../../services/product_draft_service.dart';
import 'package:uuid/uuid.dart';
import 'drafts_screen.dart';

class AddProductScreen extends ConsumerStatefulWidget {
  const AddProductScreen({super.key});

  @override
  ConsumerState<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends ConsumerState<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();
  final _styleController = TextEditingController();
  // _countInStockController removed as part of inventory management cleanup
  final _discountController = TextEditingController();
  final _skuController = TextEditingController();
  // _materialController removed

  // Enhanced product information controllers
  final _brandController = TextEditingController();
  final _manufacturerController = TextEditingController();
  final _modelNumberController = TextEditingController();
  // _weightController removed
  final _warrantyController = TextEditingController();
  final _originCountryController = TextEditingController();
  // _minOrderQuantityController removed

  // Product details controllers
  // Specification controllers removed

  // Inventory management controllers
  // Inventory management removed per request

  // Advanced pricing controllers
  final _wholeSalePriceController = TextEditingController();
  final _bulkPrice1Controller = TextEditingController();
  final _bulkQuantity1Controller = TextEditingController();
  final _bulkPrice2Controller = TextEditingController();
  final _bulkQuantity2Controller = TextEditingController();
  final _bulkPrice3Controller = TextEditingController();
  final _bulkQuantity3Controller = TextEditingController();
  // _taxRateController removed

  // Enhanced brand selection
  String? _selectedBrand; // Selected brand from dropdown
  bool _isCustomBrand = false; // Whether user selected custom brand option

  // Enhanced product properties
  String _selectedCondition = 'new';
  // _selectedWeightUnit removed
  bool _isDigitalProduct = false;
  bool _requiresShipping = true;
  bool _isTaxable = true;

  // Advanced pricing properties
  String _selectedCurrency = 'ETB';
  String _selectedPricingStrategy = 'fixed';
  bool _enableBulkPricing = false;
  bool _enableWholesalePricing = false;
  // _applyTax removed

  // Non-attribute product properties (managed locally)
  final List<String> _selectedKeywords = [];
  final List<String> _specifications = [];
  final List<String> _features = [];
  final List<String> _careInstructions = [];
  final _specController = TextEditingController();
  // Specification-related controllers removed
  final List<XFile> _selectedImages =
      []; // Changed from File to XFile for web compatibility

  // Variant creation state
  String? _currentVariantColorId; // Currently selected color for variant
  String? _currentVariantSizeId; // Currently selected size for variant
  final List<XFile> _currentVariantImages = []; // Images for current variant
  final List<Map<String, dynamic>> _createdVariants =
      []; // List of created variants

  // Product classification toggles
  bool _isNewArrival = true; // default true for convenience
  bool _isBestseller = false;
  bool _isOnSale = false;

  // UI state
  bool _isLoading = false;
  int _currentStep = 0; // Track current step (0-3)

  // Progress tracking and auto-save
  // ignore: unused_field
  double _formProgress = 0.0;
  bool _isAutoSaving = false;
  bool _hasUnsavedChanges = false;
  Timer? _autoSaveTimer;

  // Draft management
  final ProductDraftService _draftService = ProductDraftService();
  String? _draftId; // Current draft ID

  @override
  void initState() {
    super.initState();
    // Initialize draft ID
    _draftId = const Uuid().v4();

    // Load default category attributes (if any default category is available)
    // This will ensure colors are available when the widget first loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Load attributes for 'all' category by default to show standard colors
      ref
          .read(categoryAttributesProvider.notifier)
          .loadCategoryAttributes('all');

      // Check for recent draft and offer recovery
      _checkForRecentDraft();
    });

    // Initialize auto-save functionality
    _initializeAutoSave();
  }

  void _initializeAutoSave() {
    // Set up periodic auto-save (every 30 seconds)
    _autoSaveTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (_hasUnsavedChanges) {
        _performAutoSave();
      }
    });

    // Add listeners to all text controllers to track changes
    _addFormListeners();
  }

  void _addFormListeners() {
    final controllers = [
      _nameController,
      _descriptionController,
      _priceController,
      _stockController,
      _skuController,
      _brandController,
      _manufacturerController,
      _modelNumberController,
      _warrantyController,
      _originCountryController,
      // Specification controllers removed
      // Inventory controllers removed
      _specController,
      _wholeSalePriceController,
      _bulkPrice1Controller,
      _bulkQuantity1Controller,
      _bulkPrice2Controller,
      _bulkQuantity2Controller,
      _bulkPrice3Controller,
      _bulkQuantity3Controller,
    ];

    for (final controller in controllers) {
      controller.addListener(() {
        _hasUnsavedChanges = true;
        _updateFormProgress();
      });
    }
  }

  void _updateFormProgress() {
    final totalFields = 60; // Approximate total number of form fields
    var completedFields = 0;

    // Check basic information
    if (_nameController.text.isNotEmpty) completedFields++;
    if (_descriptionController.text.isNotEmpty) completedFields++;
    if (_priceController.text.isNotEmpty) completedFields++;
    if (_skuController.text.isNotEmpty) completedFields++;
    if (_selectedBrand != null || _brandController.text.isNotEmpty) {
      completedFields++;
    }
    if (_manufacturerController.text.isNotEmpty) completedFields++;
    if (_modelNumberController.text.isNotEmpty) completedFields++;
    if (_warrantyController.text.isNotEmpty) completedFields++;
    if (_originCountryController.text.isNotEmpty) completedFields++;
    // weight and min order removed from progress tracking

    // Check product details
    // Specification fields removed from progress tracking

    // Inventory checks removed from progress tracking

    // Check pricing
    // tax removed from progress tracking
    // packaging instructions removed from progress tracking

    // Check colors
    final productAttributes = ref.read(productAttributesProvider);
    if (productAttributes.selectedColorIds.isNotEmpty) completedFields++;

    // Check images
    if (_selectedImages.isNotEmpty) completedFields += 5;

    setState(() {
      _formProgress = (completedFields / totalFields).clamp(0.0, 1.0);
    });
  }

  Future<void> _performAutoSave() async {
    if (_isAutoSaving || !_hasUnsavedChanges) return;

    setState(() {
      _isAutoSaving = true;
    });

    try {
      // Create draft from current form state
      final draft = _createDraftFromCurrentState();

      // Save to local storage
      await _draftService.saveDraft(draft);

      _hasUnsavedChanges = false;
    } catch (e) {
      debugPrint('Auto-save failed: $e');
    } finally {
      setState(() {
        _isAutoSaving = false;
      });
    }
  }

  /// Check if there's a recent draft and offer to recover it
  Future<void> _checkForRecentDraft() async {
    final hasRecent = await _draftService.hasRecentDraft();
    if (!hasRecent || !mounted) return;

    final lastDraft = await _draftService.getLastDraft();
    if (lastDraft == null || !mounted) return;

    // Don't show dialog if form already has data
    if (_nameController.text.isNotEmpty) return;

    final recover = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.restore, color: Colors.blue),
                SizedBox(width: 8),
                Text('Recover Draft?'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('We found an unsaved draft from your last session:'),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lastDraft.name.isNotEmpty
                            ? lastDraft.name
                            : 'Untitled Product',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Last updated: ${_formatDateTime(lastDraft.updatedAt)}',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                      if (lastDraft.completionPercentage > 0) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: LinearProgressIndicator(
                                value: lastDraft.completionPercentage / 100,
                                backgroundColor: Colors.grey[300],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${lastDraft.completionPercentage.toInt()}%',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Start Fresh'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Recover'),
              ),
            ],
          ),
    );

    if (recover == true) {
      _loadDraft(lastDraft);
    }
  }

  /// Load a draft into the form
  void _loadDraft(ProductDraft draft) {
    setState(() {
      _draftId = draft.id;
      _nameController.text = draft.name;
      _descriptionController.text = draft.description;
      _priceController.text = draft.price ?? '';
      _brandController.text = draft.brand ?? '';
      _manufacturerController.text = draft.manufacturer ?? '';
      _modelNumberController.text = draft.modelNumber ?? '';
      _skuController.text = draft.sku ?? '';
      _warrantyController.text = draft.warranty ?? '';
      _originCountryController.text = draft.originCountry ?? '';
      _stockController.text = draft.stock ?? '';
      _discountController.text = draft.discount ?? '';
      _selectedCondition = draft.condition;
      _isDigitalProduct = draft.isDigitalProduct;
      _requiresShipping = draft.requiresShipping;
      _isTaxable = draft.isTaxable;
      _isNewArrival = draft.isNewArrival;
      _isBestseller = draft.isBestseller;
      _isOnSale = draft.isOnSale;

      // Note: Variants with images cannot be fully restored from JSON
      // as XFile requires file paths. This would need additional implementation
      // for image persistence if needed.
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Draft recovered successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  /// Create a draft from current form state
  ProductDraft _createDraftFromCurrentState() {
    // Calculate completion percentage
    var completedFields = 0;
    const totalRequiredFields =
        6; // name, desc, price, brand, condition, variants

    if (_nameController.text.isNotEmpty) completedFields++;
    if (_descriptionController.text.isNotEmpty) completedFields++;
    if (_priceController.text.isNotEmpty) completedFields++;
    if (_selectedBrand != null || _brandController.text.isNotEmpty) {
      completedFields++;
    }
    if (_selectedCondition.isNotEmpty) completedFields++;
    if (_createdVariants.isNotEmpty) completedFields++;

    final completionPercentage = (completedFields / totalRequiredFields * 100)
        .clamp(0.0, 100.0);

    // Convert variants (note: images can't be persisted in JSON, would need separate handling)
    final variantsJson =
        _createdVariants.map((v) {
          return {
            'id': v['id'],
            'colorId': v['colorId'],
            'colorLabel': v['colorLabel'],
            'sizeId': v['sizeId'],
            'sizeLabel': v['sizeLabel'],
            // Note: Images are not persisted in this simple implementation
            'imageCount': (v['images'] as List).length,
          };
        }).toList();

    return ProductDraft(
      id: _draftId ?? const Uuid().v4(),
      name: _nameController.text,
      description: _descriptionController.text,
      price: _priceController.text.isNotEmpty ? _priceController.text : null,
      brand:
          _brandController.text.isNotEmpty
              ? _brandController.text
              : _selectedBrand,
      manufacturer:
          _manufacturerController.text.isNotEmpty
              ? _manufacturerController.text
              : null,
      modelNumber:
          _modelNumberController.text.isNotEmpty
              ? _modelNumberController.text
              : null,
      sku: _skuController.text.isNotEmpty ? _skuController.text : null,
      warranty:
          _warrantyController.text.isNotEmpty ? _warrantyController.text : null,
      originCountry:
          _originCountryController.text.isNotEmpty
              ? _originCountryController.text
              : null,
      stock: _stockController.text.isNotEmpty ? _stockController.text : null,
      discount:
          _discountController.text.isNotEmpty ? _discountController.text : null,
      condition: _selectedCondition,
      isDigitalProduct: _isDigitalProduct,
      requiresShipping: _requiresShipping,
      isTaxable: _isTaxable,
      isNewArrival: _isNewArrival,
      isBestseller: _isBestseller,
      isOnSale: _isOnSale,
      variants: variantsJson,
      completionPercentage: completionPercentage,
    );
  }

  String _formatDateTime(DateTime dt) {
    final now = DateTime.now();
    final difference = now.difference(dt);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    if (difference.inDays < 7) return '${difference.inDays}d ago';

    return '${dt.day}/${dt.month}/${dt.year}';
  }

  int _getCompletedSteps() {
    int completed = 0;

    // Step 0: Basic Information
    if (_nameController.text.isNotEmpty &&
        _descriptionController.text.isNotEmpty &&
        (_selectedBrand != null || _brandController.text.isNotEmpty)) {
      completed++;
    }

    // Step 1: Pricing
    if (_priceController.text.isNotEmpty &&
        double.tryParse(_priceController.text) != null) {
      completed++;
    }

    // Step 2: Attributes & Images
    if (_currentVariantColorId != null &&
        _currentVariantSizeId != null &&
        _currentVariantImages.isNotEmpty) {
      completed++;
    }

    // Step 3: Variants
    if (_createdVariants.isNotEmpty) {
      completed++;
    }

    return completed;
  }

  bool _isStepComplete(int step) {
    switch (step) {
      case 0: // Basic Information
        return _nameController.text.isNotEmpty &&
            _descriptionController.text.isNotEmpty &&
            (_selectedBrand != null || _brandController.text.isNotEmpty);
      case 1: // Pricing
        return _priceController.text.isNotEmpty &&
            double.tryParse(_priceController.text) != null;
      case 2: // Attributes
        return _currentVariantColorId != null &&
            _currentVariantSizeId != null &&
            _currentVariantImages.isNotEmpty;
      case 3: // Variants
        return _createdVariants.isNotEmpty;
      default:
        return false;
    }
  }

  void _goToNextStep() {
    if (_currentStep < 3) {
      setState(() {
        _currentStep++;
      });
      // Scroll to top when changing steps
      Future.delayed(const Duration(milliseconds: 100), () {
        Scrollable.ensureVisible(
          context,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      });
    }
  }

  void _goToPreviousStep() {
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
      });
    }
  }

  void _goToStep(int step) {
    if (step >= 0 && step <= 3) {
      setState(() {
        _currentStep = step;
      });
    }
  }

  String _getProgressText(int completed, int total) {
    if (completed == 0) return 'Let\'s start with basic information';
    if (completed == 1) return 'Add pricing details';
    if (completed == 2) return 'Select attributes and add images';
    if (completed == 3) return 'Create product variants';
    if (completed == total) return 'Ready to publish! Review your product';
    return 'Keep going! You\'re making progress';
  }

  Widget _buildStepIndicator() {
    final steps = [
      {'icon': Icons.info_outline, 'label': 'Basic Info', 'step': 0},
      {'icon': Icons.attach_money, 'label': 'Pricing', 'step': 1},
      {'icon': Icons.palette_outlined, 'label': 'Attributes', 'step': 2},
      {'icon': Icons.style, 'label': 'Variants', 'step': 3},
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppDesignSystem.outline),
        boxShadow: [
          BoxShadow(
            color: AppDesignSystem.shadow.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children:
            steps.asMap().entries.map((entry) {
              final step = entry.value;
              final stepNum = step['step'] as int;
              final isCompleted = _isStepComplete(stepNum);
              final isCurrent = _currentStep == stepNum;
              final isClickable = stepNum <= _currentStep || isCompleted;

              return Expanded(
                child: Tooltip(
                  message:
                      isClickable
                          ? 'Go to ${step['label']}'
                          : 'Complete previous steps first',
                  child: MouseRegion(
                    cursor:
                        isClickable
                            ? SystemMouseCursors.click
                            : SystemMouseCursors.forbidden,
                    child: InkWell(
                      onTap: isClickable ? () => _goToStep(stepNum) : null,
                      borderRadius: BorderRadius.circular(24),
                      splashColor:
                          isClickable
                              ? AppDesignSystem.primary.withValues(alpha: 0.2)
                              : Colors.transparent,
                      highlightColor:
                          isClickable
                              ? AppDesignSystem.primary.withValues(alpha: 0.1)
                              : Colors.transparent,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Column(
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color:
                                    isCompleted
                                        ? AppDesignSystem.success
                                        : isCurrent
                                        ? AppDesignSystem.primary
                                        : AppDesignSystem.surfaceContainer,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color:
                                      isCompleted
                                          ? AppDesignSystem.success
                                          : isCurrent
                                          ? AppDesignSystem.primary
                                          : AppDesignSystem.outline,
                                  width: isCurrent ? 3 : 2,
                                ),
                                boxShadow:
                                    isCurrent
                                        ? [
                                          BoxShadow(
                                            color: AppDesignSystem.primary
                                                .withValues(alpha: 0.3),
                                            blurRadius: 8,
                                            offset: const Offset(0, 2),
                                          ),
                                        ]
                                        : null,
                              ),
                              child: Icon(
                                isCompleted
                                    ? Icons.check_circle
                                    : step['icon'] as IconData,
                                color:
                                    isCompleted || isCurrent
                                        ? AppDesignSystem.onPrimary
                                        : AppDesignSystem.onSurfaceVariant,
                                size: 24,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              step['label'] as String,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight:
                                    isCurrent
                                        ? FontWeight.bold
                                        : isCompleted
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                color:
                                    isCompleted || isCurrent
                                        ? AppDesignSystem.onSurface
                                        : AppDesignSystem.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            if (isCurrent)
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                width: 24,
                                height: 3,
                                decoration: BoxDecoration(
                                  color: AppDesignSystem.primary,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            if (!isClickable && !isCurrent)
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                child: Icon(
                                  Icons.lock_outline,
                                  size: 12,
                                  color: AppDesignSystem.onSurfaceVariant
                                      .withValues(alpha: 0.5),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _styleController.dispose();
    // _countInStockController removed
    _discountController.dispose();
    _skuController.dispose();
    // material controller removed

    // Enhanced product information controllers
    _brandController.dispose();
    _manufacturerController.dispose();
    _modelNumberController.dispose();
    // weight controller removed
    _warrantyController.dispose();
    _originCountryController.dispose();
    // min order controller removed

    // Product details controllers
    // Specification controllers disposed earlier have been removed

    // Inventory management removed

    // Newly added controllers
    _specController.dispose();
    _stockController.dispose();

    // Advanced pricing controllers
    _wholeSalePriceController.dispose();
    _bulkPrice1Controller.dispose();
    _bulkQuantity1Controller.dispose();
    _bulkPrice2Controller.dispose();
    _bulkQuantity2Controller.dispose();
    _bulkPrice3Controller.dispose();
    _bulkQuantity3Controller.dispose();
    // tax controller removed

    // Dispose auto-save timer
    _autoSaveTimer?.cancel();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final completedSteps = _getCompletedSteps();
    final totalSteps = 4;

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: AppDesignSystem.primary,
        foregroundColor: AppDesignSystem.onPrimary,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Add New Product',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            Text(
              'Create a new product listing',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Container(
            color: AppDesignSystem.primary,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: LinearProgressIndicator(
                        value: completedSteps / totalSteps,
                        backgroundColor: AppDesignSystem.onPrimary.withValues(
                          alpha: 0.3,
                        ),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppDesignSystem.success,
                        ),
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '$completedSteps/$totalSteps',
                      style: const TextStyle(
                        color: AppDesignSystem.onPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _getProgressText(completedSteps, totalSteps),
                  style: TextStyle(
                    color: AppDesignSystem.onPrimary.withValues(alpha: 0.9),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          if (_hasUnsavedChanges)
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppDesignSystem.warning.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.edit, size: 16, color: AppDesignSystem.warning),
                  const SizedBox(width: 4),
                  Text(
                    'Unsaved',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppDesignSystem.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          IconButton(
            icon: const Icon(Icons.drafts_outlined),
            onPressed: _navigateToDrafts,
            tooltip: 'View Drafts',
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [AppDesignSystem.surfaceVariant, AppDesignSystem.surface],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStepIndicator(),
                const SizedBox(height: 24),
                // Show only current step content
                if (_currentStep == 0) _buildBasicInfoSection(),
                if (_currentStep == 1) _buildPricingSection(),
                if (_currentStep == 2) _buildAttributesSection(),
                if (_currentStep == 3) _buildVariantsSection(),
                const SizedBox(height: 24),
                // Navigation buttons
                _buildNavigationButtons(),
                const SizedBox(height: 24),
                // Show preview only on last step
                if (_currentStep == 3) ...[
                  _buildProductPreviewSection(),
                  const SizedBox(height: 80),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavigationButtons() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppDesignSystem.outline),
        boxShadow: [
          BoxShadow(
            color: AppDesignSystem.shadow.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          if (_currentStep > 0)
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _goToPreviousStep,
                icon: const Icon(Icons.arrow_back),
                label: const Text('Previous'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          if (_currentStep > 0) const SizedBox(width: 16),
          Expanded(
            flex: _currentStep == 0 ? 1 : 2,
            child: ElevatedButton.icon(
              onPressed:
                  _currentStep < 3
                      ? (_isStepComplete(_currentStep) ? _goToNextStep : null)
                      : null,
              icon: Icon(
                _currentStep < 3 ? Icons.arrow_forward : Icons.check,
                size: 20,
              ),
              label: Text(
                _currentStep < 3 ? 'Next Step' : 'Complete',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    _isStepComplete(_currentStep)
                        ? AppDesignSystem.primary
                        : AppDesignSystem.disabled,
                foregroundColor: AppDesignSystem.onPrimary,
                padding: const EdgeInsets.symmetric(vertical: 16),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPricingSection() {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 400),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Container(
            decoration: BoxDecoration(
              color: AppDesignSystem.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppDesignSystem.outline),
              boxShadow: [
                BoxShadow(
                  color: AppDesignSystem.shadow.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Section Header
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.attach_money,
                          color: AppDesignSystem.onPrimary,
                          size: 24,
                        ),
                        SizedBox(width: 12),
                        Text(
                          'Pricing & Stock',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppDesignSystem.onPrimary,
                          ),
                        ),
                        Spacer(),
                        Text(
                          'Step 2',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppDesignSystem.onPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Main Pricing Row
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: _priceController,
                          decoration: const InputDecoration(
                            labelText: 'Price *',
                            hintText: '0.00',
                            prefixText: 'ETB ',
                            prefixIcon: Icon(Icons.attach_money),
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(12),
                              ),
                            ),
                            helperText: 'Set your product price',
                          ),
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'^\d+\.?\d{0,2}'),
                            ),
                          ],
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Price is required';
                            }
                            final price = double.tryParse(value);
                            if (price == null || price <= 0) {
                              return 'Please enter a valid price';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextFormField(
                          controller: _discountController,
                          decoration: const InputDecoration(
                            labelText: 'Discount %',
                            hintText: '0',
                            suffixText: '%',
                            prefixIcon: Icon(Icons.discount_outlined),
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(12),
                              ),
                            ),
                          ),
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'^\d{0,2}\.?\d{0,2}'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Stock Quantity
                  TextFormField(
                    controller: _stockController,
                    decoration: const InputDecoration(
                      labelText: 'Stock Quantity',
                      hintText: 'Enter available quantity',
                      prefixIcon: Icon(Icons.inventory_2_outlined),
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                      ),
                      helperText: 'Initial stock quantity',
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBasicInfoSection() {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 400),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Container(
            decoration: BoxDecoration(
              color: AppDesignSystem.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppDesignSystem.outline),
              boxShadow: [
                BoxShadow(
                  color: AppDesignSystem.shadow.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Section Header
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: AppDesignSystem.onPrimary,
                          size: 24,
                        ),
                        SizedBox(width: 12),
                        Text(
                          'Basic Information',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppDesignSystem.onPrimary,
                          ),
                        ),
                        Spacer(),
                        Text(
                          'Step 1',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppDesignSystem.onPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Product Name
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Product Name *',
                      hintText: 'Enter product name',
                      prefixIcon: Icon(Icons.label_outline),
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                      ),
                      helperText: 'Enter a clear, descriptive product name',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Product name is required';
                      }
                      if (value.trim().length < 3) {
                        return 'Product name must be at least 3 characters';
                      }
                      if (value.trim().length > 100) {
                        return 'Product name must be less than 100 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Brand and Manufacturer Row
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            DropdownButtonFormField<String>(
                              initialValue: _selectedBrand,
                              decoration: const InputDecoration(
                                labelText: 'Brand *',
                                hintText: 'Select or enter brand',
                                prefixIcon: Icon(Icons.business_outlined),
                                filled: true,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(12),
                                  ),
                                ),
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'HABESHA_KEMIS',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.local_florist,
                                        color: Colors.orange,
                                      ),
                                      SizedBox(width: 8),
                                      Text('Habesha Kemis'),
                                    ],
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: 'CHIFFON',
                                  child: Row(
                                    children: [
                                      Icon(Icons.texture, color: Colors.pink),
                                      SizedBox(width: 8),
                                      Text('Chiffon'),
                                    ],
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: 'LEATHER',
                                  child: Row(
                                    children: [
                                      Icon(Icons.work, color: Colors.brown),
                                      SizedBox(width: 8),
                                      Text('Leather'),
                                    ],
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: 'JEWELLERY',
                                  child: Row(
                                    children: [
                                      Icon(Icons.diamond, color: Colors.amber),
                                      SizedBox(width: 8),
                                      Text('Jewellery'),
                                    ],
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: 'CUSTOM',
                                  child: Row(
                                    children: [
                                      Icon(Icons.add, color: Colors.blue),
                                      SizedBox(width: 8),
                                      Text('Custom Brand'),
                                    ],
                                  ),
                                ),
                              ],
                              onChanged: (value) {
                                setState(() {
                                  _selectedBrand = value;
                                  _isCustomBrand = value == 'CUSTOM';
                                  if (!_isCustomBrand) {
                                    _brandController.text = value ?? '';
                                  }
                                });
                              },
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Brand is required';
                                }
                                return null;
                              },
                            ),
                            if (_isCustomBrand) ...[
                              const SizedBox(height: 8),
                              TextFormField(
                                controller: _brandController,
                                decoration: const InputDecoration(
                                  labelText: 'Custom Brand Name',
                                  hintText: 'Enter your brand name',
                                  prefixIcon: Icon(Icons.edit),
                                  filled: true,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.all(
                                      Radius.circular(12),
                                    ),
                                  ),
                                ),
                                validator: (value) {
                                  if (_isCustomBrand &&
                                      (value == null || value.trim().isEmpty)) {
                                    return 'Custom brand name is required';
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextFormField(
                          controller: _manufacturerController,
                          decoration: const InputDecoration(
                            labelText: 'Manufacturer',
                            hintText: 'Manufacturer name',
                            prefixIcon: Icon(Icons.factory_outlined),
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Model Number and SKU Row
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _modelNumberController,
                          decoration: const InputDecoration(
                            labelText: 'Model Number',
                            hintText: 'Model/Part number',
                            prefixIcon: Icon(Icons.model_training_outlined),
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextFormField(
                          controller: _skuController,
                          decoration: const InputDecoration(
                            labelText: 'SKU',
                            hintText: 'Stock Keeping Unit',
                            prefixIcon: Icon(Icons.qr_code_2_outlined),
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Description
                  TextFormField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Description *',
                      hintText: 'Enter detailed product description',
                      prefixIcon: Icon(Icons.description_outlined),
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                      ),
                      helperText: 'Describe features, benefits, and usage',
                    ),
                    maxLines: 4,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Description is required';
                      }
                      if (value.trim().length < 20) {
                        return 'Description must be at least 20 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Condition Dropdown
                  DropdownButtonFormField<String>(
                    initialValue: _selectedCondition,
                    decoration: const InputDecoration(
                      labelText: 'Condition *',
                      prefixIcon: Icon(Icons.stars_outlined),
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'new', child: Text('New')),
                      DropdownMenuItem(
                        value: 'used_like_new',
                        child: Text('Used - Like New'),
                      ),
                      DropdownMenuItem(
                        value: 'used_good',
                        child: Text('Used - Good'),
                      ),
                      DropdownMenuItem(
                        value: 'used_acceptable',
                        child: Text('Used - Acceptable'),
                      ),
                      DropdownMenuItem(
                        value: 'refurbished',
                        child: Text('Refurbished'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _selectedCondition = value;
                        });
                      }
                    },
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please select condition';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Origin Country and Warranty Row
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _originCountryController,
                          decoration: const InputDecoration(
                            labelText: 'Country of Origin',
                            hintText: 'Made in...',
                            prefixIcon: Icon(Icons.public_outlined),
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextFormField(
                          controller: _warrantyController,
                          decoration: const InputDecoration(
                            labelText: 'Warranty Period',
                            hintText: 'e.g., 1 year, 6 months',
                            prefixIcon: Icon(Icons.shield_outlined),
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Product Type Switches
                  Card(
                    elevation: 1,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Product Type',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),
                          SwitchListTile(
                            title: const Text('Digital Product'),
                            subtitle: const Text(
                              'No physical shipping required',
                            ),
                            value: _isDigitalProduct,
                            onChanged: (value) {
                              setState(() {
                                _isDigitalProduct = value;
                                _requiresShipping = !value;
                              });
                            },
                          ),
                          SwitchListTile(
                            title: const Text('Requires Shipping'),
                            subtitle: const Text(
                              'Physical product needs delivery',
                            ),
                            value: _requiresShipping,
                            onChanged:
                                _isDigitalProduct
                                    ? null
                                    : (value) {
                                      setState(() {
                                        _requiresShipping = value;
                                      });
                                    },
                          ),
                          SwitchListTile(
                            title: const Text('Taxable'),
                            subtitle: const Text('Subject to applicable taxes'),
                            value: _isTaxable,
                            onChanged: (value) {
                              setState(() {
                                _isTaxable = value;
                              });
                            },
                          ),
                          const SizedBox(height: 8),
                          // Product classification toggles
                          SwitchListTile(
                            title: const Text('New Arrival'),
                            subtitle: const Text('Mark as a new arrival'),
                            value: _isNewArrival,
                            onChanged: (v) => setState(() => _isNewArrival = v),
                          ),
                          SwitchListTile(
                            title: const Text('Bestseller'),
                            subtitle: const Text('Highlight as a bestseller'),
                            value: _isBestseller,
                            onChanged: (v) => setState(() => _isBestseller = v),
                          ),
                          SwitchListTile(
                            title: const Text('On Sale'),
                            subtitle: const Text('Indicate product is on sale'),
                            value: _isOnSale,
                            onChanged: (v) => setState(() => _isOnSale = v),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Material & specifications section removed

                  // Pricing and Inventory
                  Card(
                    elevation: 1,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Advanced Pricing & Inventory',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Currency and Pricing Strategy
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: _selectedCurrency,
                                  decoration: const InputDecoration(
                                    labelText: 'Currency',
                                    prefixIcon: Icon(
                                      Icons.monetization_on_outlined,
                                    ),
                                    filled: true,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.all(
                                        Radius.circular(12),
                                      ),
                                    ),
                                  ),
                                  items: const [
                                    DropdownMenuItem(
                                      value: 'ETB',
                                      child: Text('Ethiopian Birr (ETB)'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'USD',
                                      child: Text('US Dollar (USD)'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'EUR',
                                      child: Text('Euro (EUR)'),
                                    ),
                                  ],
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() {
                                        _selectedCurrency = value;
                                      });
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: _selectedPricingStrategy,
                                  decoration: const InputDecoration(
                                    labelText: 'Pricing Strategy',
                                    prefixIcon: Icon(
                                      Icons.trending_up_outlined,
                                    ),
                                    filled: true,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.all(
                                        Radius.circular(12),
                                      ),
                                    ),
                                  ),
                                  items: const [
                                    DropdownMenuItem(
                                      value: 'fixed',
                                      child: Text('Fixed Price'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'dynamic',
                                      child: Text('Dynamic Pricing'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'negotiable',
                                      child: Text('Negotiable'),
                                    ),
                                  ],
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() {
                                        _selectedPricingStrategy = value;
                                      });
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Main Pricing
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _priceController,
                                  decoration: const InputDecoration(
                                    labelText: 'Selling Price *',
                                    hintText: '0.00',
                                    prefixIcon: Icon(Icons.attach_money),
                                    filled: true,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.all(
                                        Radius.circular(12),
                                      ),
                                    ),
                                  ),
                                  keyboardType: TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                      RegExp(r'^\d+\.?\d{0,2}'),
                                    ),
                                  ],
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Price is required';
                                    }
                                    final price = double.tryParse(value);
                                    if (price == null || price <= 0) {
                                      return 'Enter a valid price';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: 16),
                              // Discount field
                              Expanded(
                                child: TextFormField(
                                  controller: _discountController,
                                  decoration: const InputDecoration(
                                    labelText: 'Discount (%)',
                                    hintText: '0',
                                    prefixIcon: Icon(Icons.percent_outlined),
                                    filled: true,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.all(
                                        Radius.circular(12),
                                      ),
                                    ),
                                  ),
                                  keyboardType: TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                      RegExp(r'^\d+\.?\d{0,2}'),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Stock Quantity
                          TextFormField(
                            controller: _stockController,
                            decoration: const InputDecoration(
                              labelText: 'Stock Quantity *',
                              hintText: '0',
                              prefixIcon: Icon(Icons.inventory_2_outlined),
                              filled: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.all(
                                  Radius.circular(12),
                                ),
                              ),
                            ),
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Stock quantity is required';
                              }
                              final stock = int.tryParse(value);
                              if (stock == null || stock < 0) {
                                return 'Enter a valid quantity';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Wholesale Pricing Toggle
                          SwitchListTile(
                            title: const Text('Enable Wholesale Pricing'),
                            subtitle: const Text(
                              'Offer discounted prices for bulk buyers',
                            ),
                            value: _enableWholesalePricing,
                            onChanged: (value) {
                              setState(() {
                                _enableWholesalePricing = value;
                              });
                            },
                          ),

                          // Wholesale Price Field
                          if (_enableWholesalePricing) ...[
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _wholeSalePriceController,
                              decoration: const InputDecoration(
                                labelText: 'Wholesale Price',
                                hintText: '0.00',
                                prefixIcon: Icon(
                                  Icons.business_center_outlined,
                                ),
                                filled: true,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(12),
                                  ),
                                ),
                                helperText: 'Price for wholesale customers',
                              ),
                              keyboardType: TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'^\d+\.?\d{0,2}'),
                                ),
                              ],
                            ),
                          ],

                          const SizedBox(height: 16),

                          // Bulk Pricing Toggle
                          SwitchListTile(
                            title: const Text('Enable Bulk Pricing'),
                            subtitle: const Text(
                              'Tiered pricing based on quantity',
                            ),
                            value: _enableBulkPricing,
                            onChanged: (value) {
                              setState(() {
                                _enableBulkPricing = value;
                              });
                            },
                          ),

                          // Bulk Pricing Tiers
                          if (_enableBulkPricing) ...[
                            const SizedBox(height: 12),
                            const Text(
                              'Bulk Pricing Tiers',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 8),
                            _buildBulkPricingTier(
                              'Tier 1',
                              _bulkQuantity1Controller,
                              _bulkPrice1Controller,
                            ),
                            const SizedBox(height: 8),
                            _buildBulkPricingTier(
                              'Tier 2',
                              _bulkQuantity2Controller,
                              _bulkPrice2Controller,
                            ),
                            const SizedBox(height: 8),
                            _buildBulkPricingTier(
                              'Tier 3',
                              _bulkQuantity3Controller,
                              _bulkPrice3Controller,
                            ),
                          ],

                          const SizedBox(height: 16),

                          // Tax settings removed
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _styleController,
                            decoration: const InputDecoration(
                              labelText: 'Style',
                              hintText: 'e.g., Casual, Formal',
                              prefixIcon: Icon(Icons.style_outlined),
                              filled: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.all(
                                  Radius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBulkPricingTier(
    String tierName,
    TextEditingController quantityController,
    TextEditingController priceController,
  ) {
    return Row(
      children: [
        Expanded(
          flex: 1,
          child: Text(
            tierName,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: TextFormField(
            controller: quantityController,
            decoration: const InputDecoration(
              labelText: 'Min Qty',
              hintText: '10',
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(8)),
              ),
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: TextFormField(
            controller: priceController,
            decoration: const InputDecoration(
              labelText: 'Price',
              hintText: '0.00',
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(8)),
              ),
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAttributesSection() {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 400),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Container(
            decoration: BoxDecoration(
              color: AppDesignSystem.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppDesignSystem.outline),
              boxShadow: [
                BoxShadow(
                  color: AppDesignSystem.shadow.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Section Header
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.palette_outlined,
                          color: AppDesignSystem.onPrimary,
                          size: 24,
                        ),
                        SizedBox(width: 12),
                        Text(
                          'Create Product Variant',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppDesignSystem.onPrimary,
                          ),
                        ),
                        Spacer(),
                        Text(
                          'Step 3',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppDesignSystem.onPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.infoContainer,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppDesignSystem.info.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 20,
                          color: AppDesignSystem.info,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Select color, size, and images for each product variant',
                            style: TextStyle(
                              color: AppDesignSystem.info,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Single Color Selection for current variant
                  _buildSingleColorSelector(),
                  const SizedBox(height: 16),
                  // Single Size Selection for current variant
                  _buildSingleSizeSelector(),
                  const SizedBox(height: 16),
                  // Variant-specific images
                  _buildVariantImageSection(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildVariantsSection() {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 400),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Container(
            decoration: BoxDecoration(
              color: AppDesignSystem.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppDesignSystem.outline),
              boxShadow: [
                BoxShadow(
                  color: AppDesignSystem.shadow.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.view_module_outlined,
                              color: AppDesignSystem.onPrimary,
                              size: 24,
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Product Variants',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppDesignSystem.onPrimary,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    _createdVariants.isEmpty
                                        ? AppDesignSystem.warning
                                        : AppDesignSystem.success,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${_createdVariants.length} variant${_createdVariants.length != 1 ? 's' : ''}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppDesignSystem.onPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Step 4',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppDesignSystem.onPrimary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Add Variant Button
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color:
                          _canAddVariant()
                              ? AppDesignSystem.successContainer
                              : AppDesignSystem.surfaceContainer,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color:
                            _canAddVariant()
                                ? AppDesignSystem.success
                                : AppDesignSystem.outline,
                        width: 2,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _canAddVariant()
                                    ? 'Variant Ready!'
                                    : 'Create a Variant',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color:
                                      _canAddVariant()
                                          ? AppDesignSystem.success
                                          : AppDesignSystem.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _canAddVariant()
                                    ? 'Click to add this variant'
                                    : 'Select color, size, and add images above',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppDesignSystem.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: _canAddVariant() ? _addVariant : null,
                          icon: const Icon(Icons.add, size: 20),
                          label: const Text('Add Variant'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                _canAddVariant()
                                    ? AppDesignSystem.success
                                    : AppDesignSystem.disabled,
                            foregroundColor: AppDesignSystem.onPrimary,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (_createdVariants.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: const Center(
                        child: Text(
                          'No variants created yet.\nSelect color, size, and images above, then click "Add Variant"',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    )
                  else
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _createdVariants.length,
                      itemBuilder: (context, index) {
                        return _buildVariantCard(index);
                      },
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildImageSection() {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 500),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Card(
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.photo_library_outlined,
                            color: Colors.black54,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Product Images',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          TextButton.icon(
                            onPressed: _pickImages,
                            icon: const Icon(Icons.add_a_photo),
                            label: const Text('Add Images'),
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.black,
                              backgroundColor: Colors.grey[100],
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton.icon(
                            onPressed: _pickCamera,
                            icon: const Icon(Icons.camera_alt),
                            label: const Text('Camera'),
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.black,
                              backgroundColor: Colors.grey[100],
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Image upload guidelines
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue[200]!),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: Colors.blue[700],
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Upload high-quality images (min 800x800px). First image becomes main product image.',
                            style: TextStyle(
                              color: Colors.blue[700],
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (_selectedImages.isEmpty)
                    _buildImageUploadZone()
                  else
                    _buildImageGrid(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildImageUploadZone() {
    return GestureDetector(
      onTap: _pickImages,
      child: Container(
        width: double.infinity,
        height: 160,
        decoration: BoxDecoration(
          border: Border.all(
            color: Colors.grey[400]!,
            style: BorderStyle.solid,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(12),
          color: Colors.grey[50],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.cloud_upload_outlined,
              size: 48,
              color: Colors.grey[600],
            ),
            const SizedBox(height: 12),
            Text(
              'Drag & Drop Images Here',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'or click to browse files',
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Select Images',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageGrid() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Images (${_selectedImages.length})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            if (_selectedImages.length < 10)
              TextButton.icon(
                onPressed: _pickImages,
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add More'),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.black54,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),

        // Main image indicator
        if (_selectedImages.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.green[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.green[200]!),
            ),
            child: Row(
              children: [
                Icon(Icons.star, color: Colors.green[700], size: 16),
                const SizedBox(width: 4),
                Text(
                  'First image is the main product image',
                  style: TextStyle(
                    color: Colors.green[700],
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),

        // Image grid
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1,
          ),
          itemCount: _selectedImages.length,
          itemBuilder: (context, index) {
            return _buildImageCard(index);
          },
        ),
      ],
    );
  }

  Widget _buildImageCard(int index) {
    final isMainImage = index == 0;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isMainImage ? Colors.green : Colors.grey[300]!,
          width: isMainImage ? 2 : 1,
        ),
      ),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: FutureBuilder<Uint8List>(
              future: _selectedImages[index].readAsBytes(),
              builder: (context, snapshot) {
                if (snapshot.hasData) {
                  return Image.memory(
                    snapshot.data!,
                    width: double.infinity,
                    height: double.infinity,
                    fit: BoxFit.cover,
                  );
                } else {
                  return Container(
                    width: double.infinity,
                    height: double.infinity,
                    color: Colors.grey[300],
                    child: const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  );
                }
              },
            ),
          ),

          // Main image badge
          if (isMainImage)
            Positioned(
              top: 6,
              left: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.green,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'MAIN',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

          // Image actions
          Positioned(
            top: 6,
            right: 6,
            child: Column(
              children: [
                // Remove button
                GestureDetector(
                  onTap: () => _removeImage(index),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),

                // Move up button (if not first)
                if (index > 0) ...[
                  const SizedBox(height: 4),
                  GestureDetector(
                    onTap: () => _moveImageUp(index),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.blue,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.keyboard_arrow_up,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Image number
          Positioned(
            bottom: 6,
            left: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '${index + 1}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // _buildEnhancedMaterialSelector removed

  /// Single color selector for variant creation
  Widget _buildSingleColorSelector() {
    final availableColors = ref.watch(categoryColorsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Select Color',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 8),
            if (_currentVariantColorId != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.check, size: 14, color: Colors.green),
                    SizedBox(width: 4),
                    Text(
                      'Selected',
                      style: TextStyle(fontSize: 12, color: Colors.green),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (availableColors.isEmpty)
          const Text('Loading colors...', style: TextStyle(color: Colors.grey))
        else
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children:
                availableColors.map((color) {
                  final isSelected = _currentVariantColorId == color.id;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _currentVariantColorId = color.id;
                      });
                    },
                    child: Container(
                      width: 80,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: isSelected ? Colors.black : Colors.grey[300]!,
                          width: isSelected ? 2 : 1,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        color:
                            isSelected ? Colors.black.withOpacity(0.05) : null,
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: Color(
                                int.parse(
                                  color.hexCode?.replaceFirst('#', '0xFF') ??
                                      '0xFF000000',
                                ),
                              ),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.grey[300]!),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            color.displayName,
                            style: const TextStyle(fontSize: 11),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
          ),
      ],
    );
  }

  /// Single size selector for variant creation
  Widget _buildSingleSizeSelector() {
    final availableSizes = ref.watch(categorySizesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Select Size',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 8),
            if (_currentVariantSizeId != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.check, size: 14, color: Colors.green),
                    SizedBox(width: 4),
                    Text(
                      'Selected',
                      style: TextStyle(fontSize: 12, color: Colors.green),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (availableSizes.isEmpty)
          const Text('Loading sizes...', style: TextStyle(color: Colors.grey))
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children:
                availableSizes.map((size) {
                  final isSelected = _currentVariantSizeId == size.id;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _currentVariantSizeId = size.id;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: isSelected ? Colors.black : Colors.grey[300]!,
                          width: isSelected ? 2 : 1,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        color: isSelected ? Colors.black : Colors.transparent,
                      ),
                      child: Text(
                        size.displayName,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.normal,
                          color: isSelected ? Colors.white : Colors.black,
                        ),
                      ),
                    ),
                  );
                }).toList(),
          ),
      ],
    );
  }

  /// Variant-specific image section
  Widget _buildVariantImageSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Text(
                  'Variant Images',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(width: 8),
                if (_currentVariantImages.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${_currentVariantImages.length} image${_currentVariantImages.length > 1 ? 's' : ''}',
                      style: const TextStyle(fontSize: 12, color: Colors.blue),
                    ),
                  ),
              ],
            ),
            TextButton.icon(
              onPressed: _pickVariantImages,
              icon: const Icon(Icons.add_photo_alternate, size: 18),
              label: const Text('Add Images'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_currentVariantImages.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: const Center(
              child: Text(
                'No images added for this variant',
                style: TextStyle(color: Colors.grey),
              ),
            ),
          )
        else
          SizedBox(
            height: 100,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _currentVariantImages.length,
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: FutureBuilder<Uint8List>(
                          future: _currentVariantImages[index].readAsBytes(),
                          builder: (context, snapshot) {
                            if (snapshot.hasData) {
                              return Image.memory(
                                snapshot.data!,
                                width: 100,
                                height: 100,
                                fit: BoxFit.cover,
                              );
                            }
                            return Container(
                              width: 100,
                              height: 100,
                              color: Colors.grey[300],
                              child: const Center(
                                child: CircularProgressIndicator(),
                              ),
                            );
                          },
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _currentVariantImages.removeAt(index);
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.red,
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
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  /// Check if a variant can be added
  bool _canAddVariant() {
    return _currentVariantColorId != null &&
        _currentVariantSizeId != null &&
        _currentVariantImages.isNotEmpty;
  }

  /// Add a variant to the list
  void _addVariant() {
    if (!_canAddVariant()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select color, size, and at least one image'),
        ),
      );
      return;
    }

    // Get color and size labels for display
    final colors = ref.read(categoryColorsProvider);
    final sizes = ref.read(categorySizesProvider);

    final colorLabel =
        colors.firstWhere((c) => c.id == _currentVariantColorId).displayName;
    final sizeLabel =
        sizes.firstWhere((s) => s.id == _currentVariantSizeId).displayName;

    final variant = {
      'id': '${_currentVariantColorId}_$_currentVariantSizeId',
      'colorId': _currentVariantColorId,
      'colorLabel': colorLabel,
      'sizeId': _currentVariantSizeId,
      'sizeLabel': sizeLabel,
      'images': List<XFile>.from(_currentVariantImages),
      'createdAt': DateTime.now().toIso8601String(),
    };

    setState(() {
      _createdVariants.add(variant);
      // Clear current selection
      _currentVariantColorId = null;
      _currentVariantSizeId = null;
      _currentVariantImages.clear();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Variant added: $colorLabel - $sizeLabel'),
        backgroundColor: Colors.green,
      ),
    );
  }

  /// Build a card for displaying a created variant
  Widget _buildVariantCard(int index) {
    final variant = _createdVariants[index];
    final images = variant['images'] as List<XFile>;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Variant images thumbnail
            if (images.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: FutureBuilder<Uint8List>(
                  future: images.first.readAsBytes(),
                  builder: (context, snapshot) {
                    if (snapshot.hasData) {
                      return Image.memory(
                        snapshot.data!,
                        width: 60,
                        height: 60,
                        fit: BoxFit.cover,
                      );
                    }
                    return Container(
                      width: 60,
                      height: 60,
                      color: Colors.grey[300],
                    );
                  },
                ),
              ),
            const SizedBox(width: 12),
            // Variant details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${variant['colorLabel']} - ${variant['sizeLabel']}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${images.length} image${images.length > 1 ? 's' : ''}',
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 8),
                  // Show all images
                  SizedBox(
                    height: 40,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: images.length,
                      itemBuilder: (context, imgIndex) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: FutureBuilder<Uint8List>(
                              future: images[imgIndex].readAsBytes(),
                              builder: (context, snapshot) {
                                if (snapshot.hasData) {
                                  return Image.memory(
                                    snapshot.data!,
                                    width: 40,
                                    height: 40,
                                    fit: BoxFit.cover,
                                  );
                                }
                                return Container(
                                  width: 40,
                                  height: 40,
                                  color: Colors.grey[300],
                                );
                              },
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            // Delete button
            IconButton(
              onPressed: () {
                setState(() {
                  _createdVariants.removeAt(index);
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Variant removed'),
                    backgroundColor: Colors.orange,
                  ),
                );
              },
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              tooltip: 'Remove variant',
            ),
          ],
        ),
      ),
    );
  }

  /// Pick images specifically for the current variant
  Future<void> _pickVariantImages() async {
    final ok = await _ensureImagePermissions();
    if (!ok) return;

    try {
      final ImagePicker picker = ImagePicker();

      final source = await showDialog<ImageSource>(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: const Text('Select Image Source'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.photo_library),
                  title: const Text('Gallery'),
                  onTap: () => Navigator.pop(context, ImageSource.gallery),
                ),
                ListTile(
                  leading: const Icon(Icons.camera_alt),
                  title: const Text('Camera'),
                  onTap: () => Navigator.pop(context, ImageSource.camera),
                ),
              ],
            ),
          );
        },
      );

      if (source == null) return;

      List<XFile> images = [];

      if (source == ImageSource.gallery) {
        images = await picker.pickMultiImage(
          maxWidth: 1920,
          maxHeight: 1920,
          imageQuality: 85,
        );
      } else {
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
          _currentVariantImages.addAll(images);
        });
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error picking images: $e')));
      }
    }
  }

  Future<void> _pickImages() async {
    // Ensure runtime permissions for Android (and iOS photo access)
    final ok = await _ensureImagePermissions();
    if (!ok) return;
    try {
      final ImagePicker picker = ImagePicker();

      // Show options for camera or gallery
      final source = await showDialog<ImageSource>(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: const Text('Select Image Source'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.photo_library),
                  title: const Text('Gallery'),
                  onTap: () => Navigator.of(context).pop(ImageSource.gallery),
                ),
                ListTile(
                  leading: const Icon(Icons.camera_alt),
                  title: const Text('Camera'),
                  onTap: () => Navigator.of(context).pop(ImageSource.camera),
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
          _selectedImages.addAll(images); // Directly add XFile objects
        });
      }
    } on PlatformException catch (e) {
      if (context.mounted) {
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
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error picking images: $e')));
      }
    }
  }

  void _removeImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
    });
  }

  Future<void> _pickCamera() async {
    // Ensure runtime permissions for camera
    final ok = await _ensureImagePermissions();
    if (!ok) return;
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );

      if (image != null) {
        setState(() {
          _selectedImages.add(image);
        });
      }
    } on PlatformException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Camera permission denied: ${e.message ?? "Please enable camera permission in app settings"}',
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
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error taking photo: $e')));
      }
    }
  }

  /// Request runtime permissions required for image picker.
  /// Returns true if permissions are granted, false otherwise.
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
          if (context.mounted) {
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
          }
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
          if (res.isPermanentlyDenied && context.mounted) {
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
              if (res.isPermanentlyDenied && context.mounted) {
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
              if (res.isPermanentlyDenied && context.mounted) {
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
            if (res.isPermanentlyDenied && context.mounted) {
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
                if (res2.isPermanentlyDenied && context.mounted) {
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

  void _moveImageUp(int index) {
    if (index > 0) {
      setState(() {
        final image = _selectedImages.removeAt(index);
        _selectedImages.insert(index - 1, image);
      });
    }
  }

  /// Generate a unique SKU based on product details and timestamp
  String _generateUniqueSKU() {
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final brandPrefix =
        _brandController.text.trim().isNotEmpty
            ? _brandController.text.trim().substring(0, 3).toUpperCase()
            : 'PRD';
    final namePrefix =
        _nameController.text.trim().isNotEmpty
            ? _nameController.text.trim().substring(0, 3).toUpperCase()
            : 'ITM';
    return '$brandPrefix-$namePrefix-$timestamp';
  }

  /// Generate a URL-friendly slug from the product name
  String _generateSlug() {
    final productName = _nameController.text.trim();
    if (productName.isEmpty) {
      return 'product-${DateTime.now().millisecondsSinceEpoch}';
    }

    // Convert to lowercase, replace spaces and special characters with hyphens
    String slug = productName
        .toLowerCase()
        .replaceAll(
          RegExp(r'[^\w\s-]'),
          '',
        ) // Remove special characters except spaces and hyphens
        .replaceAll(RegExp(r'\s+'), '-') // Replace spaces with hyphens
        .replaceAll(
          RegExp(r'-+'),
          '-',
        ) // Replace multiple hyphens with single hyphen
        .replaceAll(RegExp(r'^-|-$'), ''); // Remove leading/trailing hyphens

    // Add timestamp to ensure uniqueness
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return '$slug-$timestamp';
  }

  Future<void> _submitProduct() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Validate that at least one variant has been created
    if (_createdVariants.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please create at least one product variant'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });
    try {
      // Generate unique SKU if not provided
      final sku =
          _skuController.text.trim().isNotEmpty
              ? _skuController.text.trim()
              : _generateUniqueSKU();

      // Generate unique slug for SEO
      final slug = _generateSlug();

      // Process and upload variant data
      final List<Map<String, dynamic>> variantsData = [];
      final managementService = ref.read(productManagementServiceProvider);

      for (final variant in _createdVariants) {
        final variantImages = variant['images'] as List<XFile>;
        final List<String> variantImageUrls = [];

        // Upload images for this variant
        try {
          for (final imageFile in variantImages) {
            final imageUrl = await managementService
                .uploadProductImageFromXFile(imageFile);
            variantImageUrls.add(imageUrl);
          }
        } catch (imageError) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error uploading variant images: $imageError'),
                backgroundColor: Colors.red,
              ),
            );
          }
          setState(() {
            _isLoading = false;
          });
          return;
        }

        // Create variant data
        variantsData.add({
          'colorId': variant['colorId'],
          'colorLabel': variant['colorLabel'],
          'sizeId': variant['sizeId'],
          'sizeLabel': variant['sizeLabel'],
          'images': variantImageUrls,
          'stock': 0, // Default stock, can be updated later
          'sku': '${sku}_${variant['colorId']}_${variant['sizeId']}',
        });
      }

      // Use first variant's first image as product thumbnail
      final firstVariantImages =
          (_createdVariants.first['images'] as List<XFile>);
      List<String> thumbnailUrls = [];
      if (firstVariantImages.isNotEmpty) {
        try {
          final thumbnailUrl = await managementService
              .uploadProductImageFromXFile(firstVariantImages.first);
          thumbnailUrls.add(thumbnailUrl);
        } catch (e) {
          // Thumbnail upload failed, but continue
        }
      }

      // Map frontend/ad-hoc form fields to canonical server product fields.
      // Notes/assumptions:
      // - server expects plural fields: 'colors', 'sizes'
      // - thumbnailUrl is set to the first uploaded image if available
      // - 'isNew' on the form maps to server's 'isNewArrival'
      // - 'occasion' becomes an array on the server
      // - brand is normalized to uppercase and underscores replaced with spaces
      // - category is required by server schema; use a sensible fallback when not provided
      String normalizeBrand(String raw) {
        if (raw.trim().isEmpty) return raw.trim();
        return raw.replaceAll('_', ' ').toUpperCase();
      }

      String fallbackCategory() {
        // Prefer a sensible category derived from brand or use UNSPECIFIED
        if (_selectedBrand != null && _selectedBrand!.isNotEmpty) {
          return _selectedBrand!.replaceAll('_', ' ');
        }
        return 'UNSPECIFIED';
      }

      // originalPrice removed; pricing handled via 'price' and 'discount'

      // Extract unique color and size IDs from variants
      final colorIds =
          _createdVariants.map((v) => v['colorId'] as String).toSet().toList();
      final sizeIds =
          _createdVariants.map((v) => v['sizeId'] as String).toSet().toList();

      final productData = {
        'name': _nameController.text.trim(),
        'description': _descriptionController.text.trim(),
        'price': double.parse(_priceController.text),
        // Normalize brand for server enum/consistency
        'brand':
            _isCustomBrand
                ? _brandController.text.trim().toUpperCase()
                : normalizeBrand(
                  _selectedBrand ?? _brandController.text.trim(),
                ),
        // Provide a fallback category (server requires it)
        'category': fallbackCategory(),
        // Attributes (server expects arrays) - extracted from variants
        'colors': colorIds,
        'sizes': sizeIds,
        'material': '',
        // 'countInStock' (inventory) - include if provided
        'countInStock':
            _stockController.text.isNotEmpty
                ? int.tryParse(_stockController.text) ?? 0
                : 0,
        'style': _styleController.text.trim(),
        'discount':
            _discountController.text.isNotEmpty
                ? double.parse(_discountController.text)
                : null,
        'sku': sku,
        'slug': slug,
        'keywords': _selectedKeywords,
        'images': thumbnailUrls,
        'thumbnailUrl': thumbnailUrls.isNotEmpty ? thumbnailUrls.first : null,
        'specifications': _specifications,
        'features': _features,
        'careInstructions': _careInstructions,
        // Map UI classification toggles
        'isNewArrival': _isNewArrival,
        'isBestseller': _isBestseller,
        'isOnSale': _isOnSale,
        'status': 'pending',
        // Add variants data
        'variants': variantsData,
      }..removeWhere((key, value) => value == null);

      final product = await ref
          .read(productManagementProvider.notifier)
          .addProduct(productData);

      if (product != null && mounted) {
        // Clear form after successful submission
        _clearForm();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Product added successfully! It will be reviewed by our team.',
            ),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );

        // Navigate to manage products screen after successful addition
        try {
          context.pushReplacementNamed('manageProducts');
        } catch (e) {
          // Fallback navigation if named route fails
          context.pop();
        }
      }
    } catch (e) {
      if (mounted) {
        // Handle specific error types
        String errorMessage = 'Error adding product: $e';
        if (e.toString().toLowerCase().contains('duplicate')) {
          errorMessage =
              'A product with similar details already exists. Please check your product information.';
        } else if (e.toString().toLowerCase().contains('validation')) {
          errorMessage = 'Please check all required fields and try again.';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  /// Clear form after successful submission
  void _clearForm() {
    _nameController.clear();
    _descriptionController.clear();
    _priceController.clear();
    _styleController.clear();
    // countInStock cleared elsewhere or removed
    _discountController.clear();
    _skuController.clear();
    _brandController.clear();
    _stockController.clear();
    _specController.clear();

    setState(() {
      _selectedBrand = null;
      _isCustomBrand = false;
      _selectedKeywords.clear();
      _specifications.clear();
      _features.clear();
      _careInstructions.clear();
      _isNewArrival = true;
      _isBestseller = false;
      _isOnSale = false;
      _selectedImages.clear();
      _createdVariants.clear();
      _currentVariantColorId = null;
      _currentVariantSizeId = null;
      _currentVariantImages.clear();
    });

    // Clear attribute selections
    ref.read(productAttributesProvider.notifier).clearSelections();
  }

  Widget _buildProductPreviewSection() {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.preview_rounded, color: Colors.black54),
                const SizedBox(width: 8),
                const Text(
                  'Product Preview & Validation',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color:
                        _isProductValid()
                            ? Colors.green.shade50
                            : Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _isProductValid() ? Colors.green : Colors.orange,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _isProductValid() ? Icons.check_circle : Icons.warning,
                        size: 16,
                        color: _isProductValid() ? Colors.green : Colors.orange,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _isProductValid()
                            ? 'Ready to Publish'
                            : 'Needs Attention',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color:
                              _isProductValid()
                                  ? Colors.green.shade700
                                  : Colors.orange.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Validation Summary
            _buildValidationSummary(),
            const SizedBox(height: 24),

            // Product Preview Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.visibility,
                        size: 20,
                        color: Colors.black54,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Live Product Preview',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Product Preview Content
                  _buildProductPreviewCard(),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Final Actions
            Row(
              children: [
                // View Drafts Button
                IconButton(
                  onPressed: _navigateToDrafts,
                  icon: const Icon(Icons.drafts_outlined),
                  tooltip: 'View Drafts',
                  style: IconButton.styleFrom(
                    padding: const EdgeInsets.all(12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(color: Colors.grey[300]!),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _saveAsDraft,
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: const Text('Save Draft'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: _isProductValid() ? _submitProduct : null,
                    icon: const Icon(Icons.publish, size: 18),
                    label: const Text(
                      'Publish Product',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            // Auto-save indicator
            if (_isAutoSaving)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Colors.grey[600]!,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Auto-saving...',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildValidationSummary() {
    final validationItems = _getValidationItems();
    final completedItems =
        validationItems.where((item) => item['isValid'] == true).length;
    final totalItems = validationItems.length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.checklist, color: Colors.blue),
              const SizedBox(width: 8),
              Text(
                'Validation Summary ($completedItems/$totalItems)',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Progress Bar
          LinearProgressIndicator(
            value: completedItems / totalItems,
            backgroundColor: Colors.blue.shade100,
            valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
          ),
          const SizedBox(height: 16),

          // Validation Items
          ...validationItems.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Icon(
                    item['isValid'] == true
                        ? Icons.check_circle
                        : Icons.error_outline,
                    size: 20,
                    color: item['isValid'] == true ? Colors.green : Colors.red,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item['title'],
                      style: TextStyle(
                        color:
                            item['isValid'] == true
                                ? Colors.green.shade700
                                : Colors.red.shade700,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductPreviewCard() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Product Image Preview (from first variant)
          Container(
            height: 200,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child:
                _createdVariants.isNotEmpty &&
                        (_createdVariants.first['images'] as List<XFile>)
                            .isNotEmpty
                    ? ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        topRight: Radius.circular(12),
                      ),
                      child: FutureBuilder<Uint8List>(
                        future:
                            (_createdVariants.first['images'] as List<XFile>)
                                .first
                                .readAsBytes(),
                        builder: (context, snapshot) {
                          if (snapshot.hasData) {
                            return Image.memory(
                              snapshot.data!,
                              width: double.infinity,
                              height: double.infinity,
                              fit: BoxFit.cover,
                            );
                          } else {
                            return Container(
                              width: double.infinity,
                              height: double.infinity,
                              color: Colors.grey.shade300,
                              child: const Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    )
                    : const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.image, size: 48, color: Colors.grey),
                          SizedBox(height: 8),
                          Text(
                            'No variants created yet',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
          ),

          // Product Details
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product Name & Brand
                Text(
                  _nameController.text.isNotEmpty
                      ? _nameController.text
                      : 'Product Name',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_brandController.text.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'by ${_brandController.text}',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                  ),
                ],
                const SizedBox(height: 12),

                // Price
                Row(
                  children: [
                    Text(
                      _priceController.text.isNotEmpty
                          ? '\$${_priceController.text}'
                          : '\$0.00',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    // Original price preview removed
                  ],
                ),
                const SizedBox(height: 12),

                // Description
                Text(
                  _descriptionController.text.isNotEmpty
                      ? _descriptionController.text
                      : 'Product description will appear here...',
                  style: TextStyle(
                    fontSize: 14,
                    color:
                        _descriptionController.text.isNotEmpty
                            ? Colors.black87
                            : Colors.grey.shade500,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 16),

                // Key Details
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    if (_skuController.text.isNotEmpty)
                      _buildDetailChip('SKU: ${_skuController.text}'),
                    if (_stockController.text.isNotEmpty)
                      _buildDetailChip('Stock: ${_stockController.text}'),
                    if (_features.isNotEmpty)
                      _buildDetailChip('${_features.length} Features'),
                    if (_careInstructions.isNotEmpty)
                      _buildDetailChip('${_careInstructions.length} Care'),
                  ],
                ),

                const SizedBox(height: 12),
                // Variant Information (colors, sizes from created variants)
                if (_createdVariants.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Variants badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.blue.shade200),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.style,
                              size: 16,
                              color: Colors.blue.shade700,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${_createdVariants.length} Variant${_createdVariants.length > 1 ? 's' : ''}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.blue.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Show first few variants as preview
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children:
                            _createdVariants.take(3).map((variant) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: Colors.grey.shade300,
                                  ),
                                ),
                                child: Text(
                                  '${variant['colorLabel']} - ${variant['sizeLabel']}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              );
                            }).toList(),
                      ),
                      if (_createdVariants.length > 3)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '+${_createdVariants.length - 3} more',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
      ),
    );
  }

  List<Map<String, dynamic>> _getValidationItems() {
    return [
      {
        'title': 'Product name and description',
        'isValid':
            _nameController.text.isNotEmpty &&
            _descriptionController.text.isNotEmpty,
      },
      {
        'title': 'Product price',
        'isValid':
            _priceController.text.isNotEmpty &&
            double.tryParse(_priceController.text) != null,
      },
      {
        'title': 'At least one product variant',
        'isValid': _createdVariants.isNotEmpty,
      },
      {
        'title': 'Brand information',
        'isValid': _selectedBrand != null || _brandController.text.isNotEmpty,
      },
      {'title': 'Product condition', 'isValid': _selectedCondition.isNotEmpty},
      {
        'title': 'All variants have images',
        'isValid':
            _createdVariants.isNotEmpty &&
            _createdVariants.every(
              (v) => (v['images'] as List<XFile>).isNotEmpty,
            ),
      },
    ];
  }

  bool _isProductValid() {
    // Basic required fields
    final hasBasicInfo =
        _nameController.text.isNotEmpty &&
        _descriptionController.text.isNotEmpty;

    // Price validation
    final hasValidPrice =
        _priceController.text.isNotEmpty &&
        double.tryParse(_priceController.text) != null;

    // Brand validation
    final hasBrand = _selectedBrand != null || _brandController.text.isNotEmpty;

    // Variant validation
    final hasVariants = _createdVariants.isNotEmpty;
    final allVariantsHaveImages = _createdVariants.every(
      (v) => (v['images'] as List<XFile>).isNotEmpty,
    );

    return hasBasicInfo &&
        hasValidPrice &&
        hasBrand &&
        hasVariants &&
        allVariantsHaveImages;
  }

  Future<void> _saveAsDraft() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Create draft from current state
      final draft = _createDraftFromCurrentState();

      // Save to local storage
      final success = await _draftService.saveDraft(draft);

      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Draft saved successfully!'),
              backgroundColor: Colors.green,
              action: SnackBarAction(
                label: 'View Drafts',
                textColor: Colors.white,
                onPressed: () => _navigateToDrafts(),
              ),
            ),
          );

          // Reset unsaved changes flag
          _hasUnsavedChanges = false;
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to save draft'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save draft: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// Navigate to drafts screen
  Future<void> _navigateToDrafts() async {
    final result = await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (context) => const DraftsScreen()));

    // If a draft ID was returned, load that draft
    if (result is String) {
      final draft = await _draftService.getDraft(result);
      if (draft != null) {
        _loadDraft(draft);
      }
    }
  }
}
