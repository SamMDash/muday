import 'package:zemen/core/utils/app_logger.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import '../../../../core/design/app_design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../presentation/providers/product_management_provider.dart';
import '../../presentation/providers/attribute_provider.dart';
import '../../data/models/attribute_models.dart';
import '../../services/product_management_service.dart';
import '../../services/product_service.dart';
import '../../services/product_draft_service.dart';
import 'package:uuid/uuid.dart';
import 'drafts_screen.dart';
import '../widgets/addproducts/enhanced_image_uploader.dart';
import '../widgets/addproducts/form_validators.dart';
import '../widgets/addproducts/enhanced_color_selector.dart';
import '../widgets/addproducts/enhanced_size_selector.dart';
import '../widgets/addproducts/product_preview_widget.dart';

class AddProductScreen extends ConsumerStatefulWidget {
  const AddProductScreen({super.key});

  @override
  ConsumerState<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends ConsumerState<AddProductScreen> {
  static const List<Map<String, String>> _fallbackSizeOptions = [
    {'id': 'XS', 'displayName': 'XS'},
    {'id': 'S', 'displayName': 'S'},
    {'id': 'M', 'displayName': 'M'},
    {'id': 'L', 'displayName': 'L'},
    {'id': 'XL', 'displayName': 'XL'},
    {'id': 'XXL', 'displayName': 'XXL'},
    {'id': '38', 'displayName': 'EU 38'},
    {'id': '40', 'displayName': 'EU 40'},
    {'id': '42', 'displayName': 'EU 42'},
    {'id': '44', 'displayName': 'EU 44'},
  ];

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

  // Enhanced brand selection (brand serves as primary category)
  String? _selectedBrand; // Selected brand/category from dropdown
  bool _isCustomBrand = false; // Whether user selected custom brand option
  String? _selectedCategory;
  bool _isCustomCategory = false;
  final _customCategoryController = TextEditingController();
  bool _isLoadingBrandCategory = false;
  List<String> _availableBrands = const [];
  List<String> _availableCategories = const [];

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
  final _currentVariantStockController = TextEditingController(text: '0');
  final _currentVariantPriceController = TextEditingController();
  int _currentVariantCoverIndex = 0;
  final List<XFile> _currentVariantImages = []; // Images for current variant
  final List<Map<String, dynamic>> _createdVariants =
      []; // List of created variants

  // Product classification toggles
  bool _isNewArrival = true; // default true for convenience
  bool _isBestseller = false;
  bool _isOnSale = false;

  // UI state
  int _currentStep = 0; // Track current step (0-3)
  bool _isPublishing = false;
  String _publishingStatusText = 'Preparing your product for publishing...';

  // Progress tracking and auto-save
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
      _loadBrandCategoryOptions();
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
      _currentVariantStockController,
      _currentVariantPriceController,
      _customCategoryController,
    ];

    for (final controller in controllers) {
      controller.addListener(() {
        _hasUnsavedChanges = true;
        _updateFormProgress();
      });
    }
  }

  Future<void> _loadBrandCategoryOptions() async {
    setState(() {
      _isLoadingBrandCategory = true;
    });

    try {
      final service = ProductService();
      final brands = await service.getMainCategories(useCache: false);

      if (!mounted) return;

      setState(() {
        _availableBrands = brands;
      });

      if (_selectedBrand != null && _selectedBrand!.isNotEmpty) {
        await _loadCategoriesForBrand(_selectedBrand!);
      }
    } catch (e) {
      AppLogger.debug('Failed to load brand/category options: $e');
      if (!mounted) return;
      setState(() {
        _availableBrands = const [
          'HABESHA KEMIS',
          'LEATHER',
          'CHIFFON',
          'JEWELLERY',
          'OTHERS',
        ];
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingBrandCategory = false;
        });
      }
    }
  }

  Future<void> _loadCategoriesForBrand(String brand) async {
    if (brand == 'CUSTOM') return;

    try {
      final service = ProductService();
      final categories = await service.getSubCategories(
        brand: brand,
        useCache: false,
      );

      if (!mounted) return;

      setState(() {
        _availableCategories = categories;
        if (_selectedCategory != null &&
            !_availableCategories.contains(_selectedCategory)) {
          _selectedCategory = null;
        }
      });
    } catch (e) {
      AppLogger.debug('Failed to load categories for brand $brand: $e');
      if (!mounted) return;
      final fallback = <String, List<String>>{
        'HABESHA KEMIS': const [
          'TRADITIONAL DRESS',
          'CULTURAL ACCESSORIES',
          'WEDDING KEMIS',
          'CASUAL KEMIS',
        ],
        'LEATHER': const ['BAGS', 'BELTS', 'SHOES', 'JACKETS'],
        'CHIFFON': const ['DRESSES', 'SCARVES', 'EVENING WEAR', 'CASUAL WEAR'],
        'JEWELLERY': const ['NECKLACES', 'EARRINGS', 'BRACELETS', 'RINGS'],
      };

      setState(() {
        _availableCategories = fallback[brand] ?? const ['GENERAL'];
      });
    }
  }

  void _updateFormProgress() {
    // Form progress tracking removed - not currently displayed in UI
    // This method is kept for potential future use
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
      AppLogger.debug('Auto-save failed: $e');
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
    final normalizedDraftBrand = (draft.brand ?? '')
        .trim()
        .toUpperCase()
        .replaceAll('_', ' ');

    setState(() {
      _draftId = draft.id;
      _nameController.text = draft.name;
      _descriptionController.text = draft.description;
      _priceController.text = draft.price ?? '';
      if (normalizedDraftBrand.isNotEmpty &&
          _availableBrands.contains(normalizedDraftBrand)) {
        _selectedBrand = normalizedDraftBrand;
        _isCustomBrand = false;
        _brandController.text = normalizedDraftBrand;
      } else if ((draft.brand ?? '').trim().isNotEmpty) {
        _selectedBrand = 'CUSTOM';
        _isCustomBrand = true;
        _brandController.text = draft.brand!.trim();
      }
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

    if (_selectedBrand != null && _selectedBrand != 'CUSTOM') {
      _loadCategoriesForBrand(_selectedBrand!);
    }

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
        7; // name, desc, price, brand, category, condition, variants

    if (_nameController.text.isNotEmpty) completedFields++;
    if (_descriptionController.text.isNotEmpty) completedFields++;
    if (_priceController.text.isNotEmpty) completedFields++;
    if (_effectiveBrand() != null) {
      completedFields++;
    }
    if (_effectiveCategory() != null) completedFields++;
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

  String? _effectiveBrand() {
    if (_isCustomBrand) {
      final custom = _brandController.text.trim();
      return custom.isEmpty ? null : custom.toUpperCase();
    }
    return _selectedBrand;
  }

  String? _effectiveCategory() {
    if (_isCustomCategory) {
      final custom = _customCategoryController.text.trim();
      return custom.isEmpty ? null : custom.toUpperCase();
    }
    return _selectedCategory;
  }

  int _getCompletedSteps() {
    int completed = 0;

    // Step 0: Basic Information
    if (_nameController.text.isNotEmpty &&
        _descriptionController.text.isNotEmpty &&
        _effectiveBrand() != null &&
        _effectiveCategory() != null) {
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

    // Step 3: Preview (Variants created)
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
            _effectiveBrand() != null &&
            _effectiveCategory() != null;
      case 1: // Pricing
        return _priceController.text.isNotEmpty &&
            double.tryParse(_priceController.text) != null;
      case 2: // Attributes
        return _currentVariantColorId != null &&
            _currentVariantSizeId != null &&
            _currentVariantImages.isNotEmpty;
      case 3: // Preview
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
        if (!mounted) return;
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

  Widget _buildResponsiveFormPair({
    required Widget first,
    required Widget second,
    double spacing = 16,
    int firstFlex = 1,
    int secondFlex = 1,
  }) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktopLayout = screenWidth >= 980;

    if (!isDesktopLayout) {
      return Column(children: [first, SizedBox(height: spacing), second]);
    }

    return Row(
      children: [
        Expanded(flex: firstFlex, child: first),
        SizedBox(width: spacing),
        Expanded(flex: secondFlex, child: second),
      ],
    );
  }

  Widget _buildCompactStepIndicator() {
    final steps = [
      {'icon': Icons.info_outline, 'label': 'Basic', 'step': 0},
      {'icon': Icons.attach_money, 'label': 'Price', 'step': 1},
      {'icon': Icons.palette_outlined, 'label': 'Attributes', 'step': 2},
      {'icon': Icons.preview_outlined, 'label': 'Preview', 'step': 3},
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children:
          steps.asMap().entries.map((entry) {
            final step = entry.value;
            final stepNum = step['step'] as int;
            final isCompleted = _isStepComplete(stepNum);
            final isCurrent = _currentStep == stepNum;

            return Expanded(
              child: InkWell(
                onTap: () => _goToStep(stepNum),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 4,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color:
                              isCompleted
                                  ? AppDesignSystem.success
                                  : isCurrent
                                  ? AppDesignSystem.surfaceContainerHigh
                                  : AppDesignSystem.surfaceContainerHigh
                                      .withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color:
                                isCurrent
                                    ? AppDesignSystem.primary
                                    : AppDesignSystem.outline.withValues(
                                      alpha: 0.3,
                                    ),
                            width: 2,
                          ),
                        ),
                        child: Icon(
                          isCompleted
                              ? Icons.check_circle
                              : step['icon'] as IconData,
                          color:
                              isCompleted
                                  ? AppDesignSystem.onPrimary
                                  : isCurrent
                                  ? AppDesignSystem.primary
                                  : AppDesignSystem.onSurfaceVariant,
                          size: 20,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        step['label'] as String,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight:
                              isCurrent ? FontWeight.bold : FontWeight.normal,
                          color:
                              isCurrent
                                  ? AppDesignSystem.primary
                                  : AppDesignSystem.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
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
    _currentVariantStockController.dispose();
    _currentVariantPriceController.dispose();
    _customCategoryController.dispose();
    // tax controller removed

    // Dispose auto-save timer
    _autoSaveTimer?.cancel();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final completedSteps = _getCompletedSteps();
    final totalSteps = 4;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppDesignSystem.background,
          appBar: AppBar(
            elevation: 0,
            scrolledUnderElevation: 0,
            backgroundColor: AppDesignSystem.background,
            foregroundColor: AppDesignSystem.onBackground,
            title: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Create Product',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Modern seller listing flow',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
                ),
              ],
            ),
            actions: [
              if (_hasUnsavedChanges)
                Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppDesignSystem.warningContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.edit,
                        size: 16,
                        color: AppDesignSystem.warning,
                      ),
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
                colors: [
                  AppDesignSystem.surfaceContainerHigh.withValues(alpha: 0.65),
                  AppDesignSystem.surface,
                ],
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
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppDesignSystem.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppDesignSystem.outlineVariant,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppDesignSystem.shadow.withValues(
                              alpha: 0.06,
                            ),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  _getProgressText(completedSteps, totalSteps),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: AppDesignSystem.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              Text(
                                'Step ${_currentStep + 1}/$totalSteps',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              minHeight: 7,
                              value: (_currentStep + 1) / totalSteps,
                              backgroundColor: AppDesignSystem.surfaceContainer,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                AppDesignSystem.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildCompactStepIndicator(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Show only current step content
                    if (_currentStep == 0) _buildBasicInfoSection(),
                    if (_currentStep == 1) _buildPricingSection(),
                    if (_currentStep == 2) _buildAttributesSection(),
                    if (_currentStep == 3) _buildVariantsSection(),
                    const SizedBox(height: 24),
                    // Navigation buttons (only for steps 0-2)
                    if (_currentStep < 3) _buildNavigationButtons(),
                    if (_currentStep < 3) const SizedBox(height: 24),
                    // Draft and Publish buttons (only on Preview section - step 3)
                    if (_currentStep == 3) _buildActionButtons(),
                    if (_currentStep == 3) const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_isPublishing) _buildPublishingOverlay(),
      ],
    );
  }

  Widget _buildPublishingOverlay() {
    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.45),
        child: Center(
          child: Container(
            width: 360,
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppDesignSystem.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppDesignSystem.outline),
              boxShadow: [
                BoxShadow(
                  color: AppDesignSystem.shadow.withValues(alpha: 0.2),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppDesignSystem.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(strokeWidth: 3),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Publishing Product',
                  style: AppDesignSystem.titleMedium.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _publishingStatusText,
                  textAlign: TextAlign.center,
                  style: AppDesignSystem.bodyMedium.copyWith(
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                ),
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
              onPressed: _goToNextStep,
              icon: const Icon(Icons.arrow_forward, size: 20),
              label: const Text(
                'Next Step',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppDesignSystem.primary,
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

  /// Draft and Publish action buttons - always visible
  Widget _buildActionButtons() {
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
      child: Column(
        children: [
          // Validation status indicator
          if (!_isProductValid())
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppDesignSystem.warningContainer,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppDesignSystem.warning),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning, color: AppDesignSystem.warning, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Complete all required fields to publish',
                      style: TextStyle(
                        color: AppDesignSystem.warning,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          // Action buttons row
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
                    side: BorderSide(color: AppDesignSystem.outline),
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
                  onPressed:
                      (_isProductValid() && !_isPublishing)
                          ? _submitProduct
                          : null,
                  icon:
                      _isPublishing
                          ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppDesignSystem.onPrimary,
                            ),
                          )
                          : const Icon(Icons.publish, size: 18),
                  label: Text(
                    _isPublishing ? 'Publishing...' : 'Publish Product',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppDesignSystem.primary,
                    foregroundColor: AppDesignSystem.onPrimary,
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
                        AppDesignSystem.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Auto-saving...',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppDesignSystem.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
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
                          'Pricing & Inventory',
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

                  // Currency and Pricing Strategy
                  _buildResponsiveFormPair(
                    first: DropdownButtonFormField<String>(
                      initialValue: _selectedCurrency,
                      decoration: const InputDecoration(
                        labelText: 'Currency',
                        prefixIcon: Icon(Icons.monetization_on_outlined),
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(12)),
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
                    second: DropdownButtonFormField<String>(
                      initialValue: _selectedPricingStrategy,
                      decoration: const InputDecoration(
                        labelText: 'Pricing Strategy',
                        prefixIcon: Icon(Icons.trending_up_outlined),
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(12)),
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
                  const SizedBox(height: 16),

                  // Main Pricing Row
                  _buildResponsiveFormPair(
                    firstFlex: 2,
                    secondFlex: 1,
                    first: EnhancedTextFormField(
                      controller: _priceController,
                      label: 'Selling Price',
                      hint: '0.00',
                      helperText: ProductFormValidators.getValidationHint(
                        'price',
                      ),
                      prefixIcon: const Icon(Icons.attach_money),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d+\.?\d{0,2}'),
                        ),
                      ],
                      validator: ProductFormValidators.validatePrice,
                      required: true,
                    ),
                    second: EnhancedTextFormField(
                      controller: _discountController,
                      label: 'Discount %',
                      hint: '0',
                      helperText: ProductFormValidators.getValidationHint(
                        'discount',
                      ),
                      prefixIcon: const Icon(Icons.discount_outlined),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d{0,2}\.?\d{0,2}'),
                        ),
                      ],
                      validator: ProductFormValidators.validateDiscount,
                      required: false,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Stock Quantity
                  EnhancedTextFormField(
                    controller: _stockController,
                    label: 'Stock Quantity',
                    hint: '0',
                    helperText: ProductFormValidators.getValidationHint(
                      'stock',
                    ),
                    prefixIcon: const Icon(Icons.inventory_2_outlined),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: ProductFormValidators.validateStock,
                    required: true,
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
                        prefixIcon: Icon(Icons.business_center_outlined),
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(12)),
                        ),
                        helperText: 'Price for wholesale customers',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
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
                    subtitle: const Text('Tiered pricing based on quantity'),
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
                  EnhancedTextFormField(
                    controller: _nameController,
                    label: 'Product Name',
                    hint: 'Enter product name',
                    helperText: ProductFormValidators.getValidationHint('name'),
                    prefixIcon: const Icon(Icons.label_outline),
                    keyboardType: TextInputType.text,
                    maxLength: 200,
                    textCapitalization: TextCapitalization.sentences,
                    validator: ProductFormValidators.validateProductName,
                    required: true,
                  ),
                  const SizedBox(height: 16),

                  // Brand and Manufacturer Row
                  _buildResponsiveFormPair(
                    first: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: _selectedBrand,
                          decoration: InputDecoration(
                            labelText: 'Brand *',
                            hintText: 'Select product brand',
                            helperText:
                                'Home/Search tabs are built from brands',
                            prefixIcon: const Icon(Icons.category_outlined),
                            suffixIcon:
                                _isLoadingBrandCategory
                                    ? const Padding(
                                      padding: EdgeInsets.all(12),
                                      child: SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    )
                                    : null,
                            filled: true,
                            border: const OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(12),
                              ),
                            ),
                          ),
                          items: [
                            ..._availableBrands.map(
                              (brand) => DropdownMenuItem<String>(
                                value: brand,
                                child: Text(brand),
                              ),
                            ),
                            const DropdownMenuItem<String>(
                              value: 'CUSTOM',
                              child: Text('Custom Brand'),
                            ),
                          ],
                          onChanged: (value) async {
                            setState(() {
                              _selectedBrand = value;
                              _isCustomBrand = value == 'CUSTOM';
                              _isCustomCategory = false;
                              _selectedCategory = null;
                              _availableCategories = const [];
                              if (!_isCustomBrand) {
                                _brandController.text = value ?? '';
                              }
                            });

                            if (value != null &&
                                value.isNotEmpty &&
                                value != 'CUSTOM') {
                              await _loadCategoriesForBrand(value);
                            }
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
                          EnhancedTextFormField(
                            controller: _brandController,
                            label: 'Custom Brand Name',
                            hint: 'Enter custom brand name',
                            helperText:
                                'Custom brands are saved after product publish',
                            prefixIcon: const Icon(Icons.edit),
                            validator: (value) {
                              if (_isCustomBrand) {
                                return ProductFormValidators.validateBrand(
                                  value,
                                );
                              }
                              return null;
                            },
                            required: _isCustomBrand,
                          ),
                        ],
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedCategory,
                          decoration: const InputDecoration(
                            labelText: 'Category *',
                            hintText: 'Select category under selected brand',
                            prefixIcon: Icon(Icons.list_alt_outlined),
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(12),
                              ),
                            ),
                          ),
                          items: [
                            ..._availableCategories.map(
                              (category) => DropdownMenuItem<String>(
                                value: category,
                                child: Text(category),
                              ),
                            ),
                            const DropdownMenuItem<String>(
                              value: 'CUSTOM',
                              child: Text('Custom Category'),
                            ),
                          ],
                          onChanged: (value) {
                            setState(() {
                              _isCustomCategory = value == 'CUSTOM';
                              _selectedCategory =
                                  _isCustomCategory ? null : value;
                              if (!_isCustomCategory) {
                                _customCategoryController.clear();
                              }
                            });
                          },
                          validator: (value) {
                            if (_isCustomCategory) {
                              return null;
                            }
                            if (value == null || value.trim().isEmpty) {
                              return 'Category is required';
                            }
                            return null;
                          },
                        ),
                        if (_isCustomCategory) ...[
                          const SizedBox(height: 8),
                          EnhancedTextFormField(
                            controller: _customCategoryController,
                            label: 'Custom Category Name',
                            hint: 'Enter category under selected brand',
                            helperText:
                                'Custom categories are stored under this brand',
                            prefixIcon: const Icon(Icons.edit_note_outlined),
                            validator: (value) {
                              if (_isCustomCategory &&
                                  (value == null || value.trim().isEmpty)) {
                                return 'Custom category is required';
                              }
                              return null;
                            },
                            required: _isCustomCategory,
                          ),
                        ],
                      ],
                    ),
                    second: TextFormField(
                      controller: _manufacturerController,
                      decoration: const InputDecoration(
                        labelText: 'Manufacturer',
                        hintText: 'Manufacturer name',
                        prefixIcon: Icon(Icons.factory_outlined),
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(12)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Model Number and SKU Row
                  _buildResponsiveFormPair(
                    first: TextFormField(
                      controller: _modelNumberController,
                      decoration: const InputDecoration(
                        labelText: 'Model Number',
                        hintText: 'Model/Part number',
                        prefixIcon: Icon(Icons.model_training_outlined),
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(12)),
                        ),
                      ),
                    ),
                    second: EnhancedTextFormField(
                      controller: _skuController,
                      label: 'SKU',
                      hint: 'Stock Keeping Unit',
                      helperText: ProductFormValidators.getValidationHint(
                        'sku',
                      ),
                      prefixIcon: const Icon(Icons.qr_code_2_outlined),
                      validator: ProductFormValidators.validateSku,
                      required: false,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Description
                  EnhancedTextFormField(
                    controller: _descriptionController,
                    label: 'Description',
                    hint: 'Enter detailed product description',
                    helperText: ProductFormValidators.getValidationHint(
                      'description',
                    ),
                    prefixIcon: const Icon(Icons.description_outlined),
                    keyboardType: TextInputType.multiline,
                    maxLines: 4,
                    minLines: 3,
                    maxLength: 2000,
                    textCapitalization: TextCapitalization.sentences,
                    validator: ProductFormValidators.validateDescription,
                    required: true,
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
                  _buildResponsiveFormPair(
                    first: TextFormField(
                      controller: _originCountryController,
                      decoration: const InputDecoration(
                        labelText: 'Country of Origin',
                        hintText: 'Made in...',
                        prefixIcon: Icon(Icons.public_outlined),
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(12)),
                        ),
                      ),
                    ),
                    second: TextFormField(
                      controller: _warrantyController,
                      decoration: const InputDecoration(
                        labelText: 'Warranty Period',
                        hintText: 'e.g., 1 year, 6 months',
                        prefixIcon: Icon(Icons.shield_outlined),
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(12)),
                        ),
                      ),
                    ),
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

                  // Pricing section moved to dedicated pricing step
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
                          'Create Product Variants',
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
                            'Select color, size, and images for each product variant, then click "Add Variant"',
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
                  _buildResponsiveFormPair(
                    first: TextFormField(
                      controller: _currentVariantStockController,
                      decoration: const InputDecoration(
                        labelText: 'Variant Stock *',
                        hintText: '0',
                        prefixIcon: Icon(Icons.inventory_2_outlined),
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(12)),
                        ),
                      ),
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                    second: TextFormField(
                      controller: _currentVariantPriceController,
                      decoration: const InputDecoration(
                        labelText: 'Variant Price (optional)',
                        hintText: 'Use base price if empty',
                        prefixIcon: Icon(Icons.price_change_outlined),
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(12)),
                        ),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d+\.?\d{0,2}'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Variant-specific images
                  _buildVariantImageSection(),
                  const SizedBox(height: 20),
                  // Add Variant Button - MOVED HERE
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
                                    ? 'Click to add this variant to your product'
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
                  // Show created variants list
                  if (_createdVariants.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Divider(color: AppDesignSystem.outline),
                    const SizedBox(height: 16),
                    // Variants list header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.inventory_2,
                              size: 20,
                              color: AppDesignSystem.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Created Variants (${_createdVariants.length})',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        TextButton.icon(
                          onPressed: () {
                            setState(() {
                              _createdVariants.clear();
                            });
                          },
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: const Text('Clear All'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppDesignSystem.error,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Variants list
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _createdVariants.length,
                      itemBuilder: (context, index) {
                        return _buildVariantCard(index);
                      },
                    ),
                  ],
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
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.preview_outlined,
                              color: AppDesignSystem.onPrimary,
                              size: 24,
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Preview & Validation',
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

                  // Validation Status Card
                  _buildValidationStatusCard(),

                  const SizedBox(height: 24),

                  // Product Preview Section
                  _buildProductPreview(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Build live product preview using ProductCard
  Widget _buildProductPreview() {
    // Need at least name and one variant with image to show preview
    if (_nameController.text.isEmpty || _createdVariants.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: AppDesignSystem.surfaceContainer,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppDesignSystem.outline),
        ),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.preview_outlined,
                size: 64,
                color: AppDesignSystem.onSurfaceVariant,
              ),
              const SizedBox(height: 16),
              Text(
                'Product Preview',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppDesignSystem.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Fill in product details and add variants to see how it will look to customers',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: AppDesignSystem.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Get first variant for preview
    final firstVariant = _createdVariants.first;
    final variantImages = firstVariant['images'] as List<XFile>;

    // Build variant objects for preview widget
    final variantList =
        _createdVariants.map((v) {
          return {
            'id': 'preview_${v['colorId']}_${v['sizeId']}',
            'color': null, // Color object not available in simple variant data
            'colorName': v['colorLabel'] as String,
            'sizeName': v['sizeLabel'] as String,
          };
        }).toList();

    return Container(
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppDesignSystem.outline),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Preview header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppDesignSystem.surfaceContainer,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.visibility,
                  color: AppDesignSystem.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Live Product Preview',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppDesignSystem.primary,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppDesignSystem.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'How customers will see it',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppDesignSystem.onPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Use ProductPreviewWidget for enhanced marketplace-style preview
          ProductPreviewWidget(
            productName: _nameController.text.trim(),
            productDescription: _descriptionController.text.trim(),
            basePrice: double.tryParse(_priceController.text) ?? 0.0,
            discountPercentage:
                double.tryParse(_discountController.text) ?? 0.0,
            stockCount: int.tryParse(_stockController.text) ?? 0,
            images: variantImages,
            variants: variantList,
            isFullScreen: false,
          ),
        ],
      ),
    );
  }

  /// Build validation status card showing product readiness
  Widget _buildValidationStatusCard() {
    final hasBasicInfo =
        _nameController.text.isNotEmpty &&
        _descriptionController.text.isNotEmpty;
    final hasValidPrice =
        _priceController.text.isNotEmpty &&
        double.tryParse(_priceController.text) != null;
    final hasBrand = _effectiveBrand() != null;
    final hasCategory = _effectiveCategory() != null;
    final hasVariants = _createdVariants.isNotEmpty;
    final allVariantsHaveImages = _createdVariants.every(
      (v) => (v['images'] as List<XFile>).isNotEmpty,
    );

    final isValid =
        hasBasicInfo &&
        hasValidPrice &&
        hasBrand &&
        hasCategory &&
        hasVariants &&
        allVariantsHaveImages;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:
            isValid
                ? AppDesignSystem.successContainer
                : AppDesignSystem.warningContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isValid ? AppDesignSystem.success : AppDesignSystem.warning,
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isValid ? Icons.check_circle : Icons.warning,
                color:
                    isValid ? AppDesignSystem.success : AppDesignSystem.warning,
                size: 24,
              ),
              const SizedBox(width: 12),
              Text(
                isValid ? 'Product Ready to Publish!' : 'Product Validation',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color:
                      isValid
                          ? AppDesignSystem.success
                          : AppDesignSystem.warning,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildValidationItem(
            'Basic Information',
            hasBasicInfo,
            'Name and description required',
          ),
          _buildValidationItem(
            'Valid Price',
            hasValidPrice,
            'Price must be a valid number',
          ),
          _buildValidationItem(
            'Brand Selected',
            hasBrand,
            'Select a product brand',
          ),
          _buildValidationItem(
            'Category Selected',
            hasCategory,
            'Select a category under the selected brand',
          ),
          _buildValidationItem(
            'Variants Created',
            hasVariants,
            'At least one variant required',
          ),
          _buildValidationItem(
            'Variant Images',
            allVariantsHaveImages,
            'All variants must have at least one image',
          ),
        ],
      ),
    );
  }

  /// Build individual validation item
  Widget _buildValidationItem(String label, bool isValid, String requirement) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(
            isValid ? Icons.check_circle : Icons.cancel,
            size: 18,
            color: isValid ? AppDesignSystem.success : AppDesignSystem.error,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color:
                        isValid
                            ? AppDesignSystem.onSurface
                            : AppDesignSystem.onSurfaceVariant,
                  ),
                ),
                if (!isValid)
                  Text(
                    requirement,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppDesignSystem.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // _buildEnhancedMaterialSelector removed

  /// Single color selector for variant creation
  Widget _buildSingleColorSelector() {
    return EnhancedColorSelector(
      selectedColorId: _currentVariantColorId,
      onColorChanged: (colorId) {
        setState(() {
          _currentVariantColorId = colorId;
        });
      },
      title: 'Select Color for Variant',
      required: true,
      helperText: 'Choose the color for this variant',
      category: 'all',
    );
  }

  /// Single Size Selection for current variant
  Widget _buildSingleSizeSelector() {
    final availableSizes = ref.watch(categorySizesProvider);
    final sizeOptions = _normalizeSizeOptions(availableSizes);

    return EnhancedSizeSelector(
      availableSizes: sizeOptions,
      selectedSizeId: _currentVariantSizeId,
      onSizeChanged: (sizeId) {
        setState(() {
          _currentVariantSizeId = sizeId;
        });
      },
      title: 'Select Size',
      required: true,
      helperText: 'Choose the size for this variant',
      isLoading: false,
      sizeDisplayBuilder: (size) {
        if (size is Map && size.containsKey('displayName')) {
          return size['displayName'] as String;
        }
        if (size is Map && size.containsKey('name')) {
          return size['name'] as String;
        }
        return size.toString();
      },
    );
  }

  List<Map<String, String>> _normalizeSizeOptions(List<dynamic> rawSizes) {
    final normalized = <Map<String, String>>[];

    for (final size in rawSizes) {
      if (size is AttributeValue) {
        normalized.add({
          'id': size.id,
          'displayName':
              size.displayName.isNotEmpty ? size.displayName : size.value,
        });
        continue;
      }

      if (size is Map) {
        final id =
            (size['id'] ?? size['_id'] ?? size['value'] ?? size['name'])
                ?.toString();
        final label =
            (size['displayName'] ?? size['value'] ?? size['name'] ?? size['id'])
                ?.toString();

        if (id != null && id.isNotEmpty && label != null && label.isNotEmpty) {
          normalized.add({'id': id, 'displayName': label});
        }
      }
    }

    return normalized.isNotEmpty ? normalized : _fallbackSizeOptions;
  }

  String _resolveSizeLabel(String? sizeId, List<dynamic> rawSizes) {
    if (sizeId == null || sizeId.isEmpty) return 'Unknown Size';

    final options = _normalizeSizeOptions(rawSizes);
    for (final option in options) {
      if (option['id'] == sizeId) {
        return option['displayName'] ?? sizeId;
      }
    }

    return sizeId;
  }

  /// Variant-specific image section
  Widget _buildVariantImageSection() {
    final hasImages = _currentVariantImages.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppDesignSystem.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppDesignSystem.outline),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.photo_library_outlined,
                      size: 18,
                      color: AppDesignSystem.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Variant Image Studio',
                          style: AppDesignSystem.titleSmall.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Upload, reorder, then choose the cover image.',
                          style: AppDesignSystem.bodySmall.copyWith(
                            color: AppDesignSystem.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.surfaceContainer,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppDesignSystem.outline),
                    ),
                    child: Text(
                      '${_currentVariantImages.length}/10',
                      style: AppDesignSystem.labelSmall.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              EnhancedImageUploader(
                images: _currentVariantImages,
                onImagesChanged: (images) {
                  setState(() {
                    _currentVariantImages
                      ..clear()
                      ..addAll(images);
                    if (_currentVariantImages.isEmpty) {
                      _currentVariantCoverIndex = 0;
                    } else if (_currentVariantCoverIndex >=
                        _currentVariantImages.length) {
                      _currentVariantCoverIndex =
                          _currentVariantImages.length - 1;
                    }
                  });
                },
                title: 'Variant Images',
                maxImages: 10,
                allowMultiple: true,
              ),
            ],
          ),
        ),
        if (hasImages) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppDesignSystem.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppDesignSystem.outline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      size: 16,
                      color: AppDesignSystem.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Choose Cover Image',
                      style: AppDesignSystem.labelLarge.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Image ${_currentVariantCoverIndex + 1} selected',
                      style: AppDesignSystem.labelSmall.copyWith(
                        color: AppDesignSystem.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 88,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _currentVariantImages.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      return _buildVariantCoverSelectorTile(index);
                    },
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'The cover image appears first in customer listings.',
                  style: AppDesignSystem.bodySmall.copyWith(
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildVariantCoverSelectorTile(int index) {
    final isCover = index == _currentVariantCoverIndex;

    return InkWell(
      onTap: () {
        setState(() {
          _currentVariantCoverIndex = index;
        });
      },
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 88,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isCover ? AppDesignSystem.primary : AppDesignSystem.outline,
            width: isCover ? 2 : 1,
          ),
          boxShadow:
              isCover
                  ? [
                    BoxShadow(
                      color: AppDesignSystem.primary.withValues(alpha: 0.22),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ]
                  : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(11),
          child: Stack(
            fit: StackFit.expand,
            children: [
              FutureBuilder<Uint8List>(
                future: _currentVariantImages[index].readAsBytes(),
                builder: (context, snapshot) {
                  if (snapshot.hasData) {
                    return Image.memory(snapshot.data!, fit: BoxFit.cover);
                  }
                  if (snapshot.hasError) {
                    return Container(
                      color: AppDesignSystem.surfaceContainer,
                      child: const Icon(Icons.broken_image_outlined),
                    );
                  }
                  return Container(
                    color: AppDesignSystem.surfaceContainer,
                    child: const Center(
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  );
                },
              ),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.12),
                      Colors.black.withValues(alpha: 0.35),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 6,
                left: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '#${index + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              if (isCover)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppDesignSystem.primary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Icon(
                      Icons.check,
                      color: AppDesignSystem.onPrimary,
                      size: 12,
                    ),
                  ),
                ),
              Positioned(
                left: 6,
                right: 6,
                bottom: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color:
                        isCover
                            ? AppDesignSystem.primary
                            : Colors.black.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isCover ? 'COVER' : 'Set Cover',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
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
    final sizeLabel = _resolveSizeLabel(_currentVariantSizeId, sizes);
    final variantStock = int.tryParse(_currentVariantStockController.text) ?? 0;
    final variantPrice =
        _currentVariantPriceController.text.trim().isEmpty
            ? null
            : double.tryParse(_currentVariantPriceController.text.trim());

    final variant = {
      'id': '${_currentVariantColorId}_$_currentVariantSizeId',
      'colorId': _currentVariantColorId,
      'colorLabel': colorLabel,
      'sizeId': _currentVariantSizeId,
      'sizeLabel': sizeLabel,
      'stock': variantStock,
      'price': variantPrice,
      'coverIndex': _currentVariantCoverIndex,
      'images': List<XFile>.from(_currentVariantImages),
      'createdAt': DateTime.now().toIso8601String(),
    };

    final alreadyExists = _createdVariants.any(
      (v) =>
          v['colorId'] == variant['colorId'] &&
          v['sizeId'] == variant['sizeId'],
    );
    if (alreadyExists) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This color and size combination already exists'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _createdVariants.add(variant);
      // Clear current selection
      _currentVariantColorId = null;
      _currentVariantSizeId = null;
      _currentVariantImages.clear();
      _currentVariantStockController.text = '0';
      _currentVariantPriceController.clear();
      _currentVariantCoverIndex = 0;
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
                  const SizedBox(height: 4),
                  Text(
                    'Stock: ${variant['stock'] ?? 0}'
                    '${variant['price'] != null ? '  •  Price: ${variant['price']}' : ''}',
                    style: TextStyle(fontSize: 13, color: Colors.grey[700]),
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

  /// Generate a unique SKU based on product details and timestamp
  String _generateUniqueSKU() {
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    String safePrefix(String input, String fallback) {
      final normalized = input.trim();
      if (normalized.isEmpty) return fallback;
      final maxLen = normalized.length >= 3 ? 3 : normalized.length;
      return normalized.substring(0, maxLen).toUpperCase();
    }

    final brandPrefix =
        _brandController.text.trim().isNotEmpty
            ? safePrefix(_brandController.text, 'PRD')
            : safePrefix(_selectedBrand ?? '', 'PRD');
    final namePrefix =
        _nameController.text.trim().isNotEmpty
            ? safePrefix(_nameController.text, 'ITM')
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
    if (kDebugMode) {
      AppLogger.debug('🚀 _submitProduct called');
    }

    if (!_formKey.currentState!.validate()) {
      if (kDebugMode) {
        AppLogger.debug('❌ Form validation failed');
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in all required fields correctly'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Validate that at least one variant has been created
    if (_createdVariants.isEmpty) {
      if (kDebugMode) {
        AppLogger.debug('❌ No variants created');
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please create at least one product variant'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (kDebugMode) {
      debugPrint(
        '✅ Starting product submission with ${_createdVariants.length} variants',
      );
    }

    if (mounted) {
      setState(() {
        _isPublishing = true;
        _publishingStatusText =
            'Uploading variant images and preparing data...';
      });
    }

    // Submit product logic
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
      final basePrice = double.tryParse(_priceController.text.trim()) ?? 0;

      for (final variant in _createdVariants) {
        if (mounted) {
          setState(() {
            _publishingStatusText =
                'Uploading images for ${variant['colorLabel']} / ${variant['sizeLabel']}...';
          });
        }

        final variantImages = variant['images'] as List<XFile>;
        final orderedImages = List<XFile>.from(variantImages);
        final requestedCoverIndex = (variant['coverIndex'] as int?) ?? 0;
        if (orderedImages.isNotEmpty &&
            requestedCoverIndex >= 0 &&
            requestedCoverIndex < orderedImages.length &&
            requestedCoverIndex != 0) {
          final coverImage = orderedImages.removeAt(requestedCoverIndex);
          orderedImages.insert(0, coverImage);
        }
        final List<String> variantImageUrls = [];

        // Upload images for this variant
        try {
          for (final imageFile in orderedImages) {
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
          return;
        }

        final variantPrice = (variant['price'] as num?)?.toDouble();
        final priceAdjustment =
            (variantPrice != null && basePrice > 0)
                ? (variantPrice - basePrice)
                : 0.0;

        // Create variant data
        variantsData.add({
          'colorId': variant['colorId'],
          'colorLabel': variant['colorLabel'],
          'sizeId': variant['sizeId'],
          'sizeLabel': variant['sizeLabel'],
          'images': variantImageUrls,
          'primaryImage':
              variantImageUrls.isNotEmpty ? variantImageUrls.first : null,
          'stock': (variant['stock'] as int?) ?? 0,
          'priceAdjustment': priceAdjustment,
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

      // If thumbnail upload fails, fall back to first uploaded variant image URL.
      if (thumbnailUrls.isEmpty && variantsData.isNotEmpty) {
        final firstVariantUrls =
            (variantsData.first['images'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const <String>[];
        if (firstVariantUrls.isNotEmpty) {
          thumbnailUrls = [firstVariantUrls.first];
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

      final selectedBrand = normalizeBrand(_effectiveBrand() ?? 'OTHERS');
      final selectedCategory = normalizeBrand(
        _effectiveCategory() ?? 'GENERAL',
      );

      // originalPrice removed; pricing handled via 'price' and 'discount'

      // Extract unique color and size IDs from variants
      final colorIds =
          _createdVariants.map((v) => v['colorId'] as String).toSet().toList();
      final sizeIds =
          _createdVariants.map((v) => v['sizeId'] as String).toSet().toList();

      final parsedStock =
          _stockController.text.isNotEmpty
              ? int.tryParse(_stockController.text) ?? 0
              : 0;

      final productData = {
        'name': _nameController.text.trim(),
        'description': _descriptionController.text.trim(),
        'price': double.parse(_priceController.text),
        'currency': _selectedCurrency, // Add currency to product data
        'brand': selectedBrand,
        'category': selectedCategory,
        // Attributes (server expects arrays) - extracted from variants
        'colors': colorIds,
        'sizes': sizeIds,
        'material': '',
        // 'countInStock' (inventory) - include if provided
        'countInStock': parsedStock,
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
        setState(() {
          _publishingStatusText =
              'Product published successfully. Redirecting...';
        });

        await Future.delayed(const Duration(milliseconds: 900));
        if (!mounted) return;

        // Close publishing overlay before showing confirmation dialog.
        setState(() {
          _isPublishing = false;
        });

        // Clear form after successful submission
        _clearForm();

        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder:
              (dialogContext) => AlertDialog(
                title: const Row(
                  children: [
                    Icon(Icons.info_outline, color: AppDesignSystem.primary),
                    SizedBox(width: 8),
                    Text('Product Submitted'),
                  ],
                ),
                content: const Text(
                  'Your product has been submitted for admin review. Once the admin approves your product, you will receive a notification.',
                ),
                actions: [
                  FilledButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: const Text('Go to Manage Products'),
                  ),
                ],
              ),
        );
        if (!mounted) return;

        // Navigate to manage products screen after successful addition
        try {
          context.pushReplacementNamed('manageProducts');
        } catch (e) {
          // Fallback navigation to home if named route fails
          if (mounted) {
            context.go('/');
          }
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
          _isPublishing = false;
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
      _selectedCategory = null;
      _isCustomCategory = false;
      _availableCategories = const [];
      _customCategoryController.clear();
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
      _currentVariantCoverIndex = 0;
    });

    // Clear attribute selections
    ref.read(productAttributesProvider.notifier).clearSelections();
    _loadBrandCategoryOptions();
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
    final hasBrand = _effectiveBrand() != null;
    final hasCategory = _effectiveCategory() != null;

    // Variant validation
    final hasVariants = _createdVariants.isNotEmpty;
    final allVariantsHaveImages = _createdVariants.every(
      (v) => (v['images'] as List<XFile>).isNotEmpty,
    );

    return hasBasicInfo &&
        hasValidPrice &&
        hasBrand &&
        hasCategory &&
        hasVariants &&
        allVariantsHaveImages;
  }

  Future<void> _saveAsDraft() async {
    // Save draft logic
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
