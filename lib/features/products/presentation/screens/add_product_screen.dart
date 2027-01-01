import 'package:zemen/core/utils/app_logger.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import '../../../../core/design/app_design_system.dart';
import '../../../../core/design/muday_glass_surface.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/shared/constants/catalog_taxonomy.dart';
import '../../presentation/providers/product_management_provider.dart';
import '../../services/product_management_service.dart';
import '../../services/product_service.dart';
import '../../services/product_draft_service.dart';
import 'package:uuid/uuid.dart';
import 'drafts_screen.dart';
import '../widgets/addproducts/enhanced_image_uploader.dart';
import '../widgets/addproducts/form_validators.dart';
import '../widgets/addproducts/product_preview_widget.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

class AddProductScreen extends ConsumerStatefulWidget {
  const AddProductScreen({super.key, this.productId});

  final String? productId;

  @override
  ConsumerState<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends ConsumerState<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _specificationsController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();
  final _styleController = TextEditingController();
  // _countInStockController removed as part of inventory management cleanup
  final _discountController = TextEditingController();
  final _skuController = TextEditingController();
  // _materialController removed

  // Enhanced product information controllers
  final _manufacturerController = TextEditingController();
  final _productBrandController = TextEditingController();

  // Advanced pricing controllers (kept for draft compatibility)
  final _wholeSalePriceController = TextEditingController();
  final _bulkPrice1Controller = TextEditingController();
  final _bulkQuantity1Controller = TextEditingController();
  final _bulkPrice2Controller = TextEditingController();
  final _bulkQuantity2Controller = TextEditingController();
  final _bulkPrice3Controller = TextEditingController();
  final _bulkQuantity3Controller = TextEditingController();

  // Backend columns remain brand/category for compatibility; the form uses
  // them as category/subcategory.
  String? _selectedBrand; // Selected primary category
  String? _selectedCategory; // Selected subcategory
  bool _isLoadingBrandCategory = false;
  List<String> _availableBrands = const [];
  List<String> _availableCategories = const [];

  // Pricing properties
  String _selectedCurrency = 'ETB';
  String _selectedPricingStrategy = 'fixed';
  String _selectedAvailabilityStatus = 'available';

  // Non-attribute product properties (managed locally)
  final List<ProductImageEntry> _selectedImages = [];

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

    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Check if we're editing an existing product
      if (widget.productId != null) {
        _loadExistingProduct(widget.productId!);
      } else {
        // Check for recent draft and offer recovery
        _checkForRecentDraft();
      }
      _loadBrandCategoryOptions();
    });

    // Initialize auto-save functionality
    _initializeAutoSave();
  }

  Future<void> _loadExistingProduct(String productId) async {
    try {
      setState(() {
        _isPublishing = true;
        _publishingStatusText = 'Loading product data...';
      });
      final productService = ref.read(productServiceProvider);
      final product = await productService.fetchProductById(
        productId,
        useCache: false,
      );

      final currentUser = ref.read(authServiceProvider).user;
      final canManageProduct =
          currentUser?.isAdmin == true ||
          (currentUser?.isSeller == true && currentUser?.id == product.sellerId);

      if (!canManageProduct) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('You can only edit your own products'),
              backgroundColor: AppDesignSystem.error,
            ),
          );
          Navigator.of(context).pop();
        }
        return;
      }

      // Prefill all fields
      setState(() {
        _nameController.text = product.name;
        _descriptionController.text = product.description;
        _specificationsController.text = product.specifications.join('\n');
        _priceController.text = product.price.toString();
        _stockController.text =
            product.countInStock < 0 ? '' : product.countInStock.toString();
        _selectedAvailabilityStatus = product.availabilityStatus;
        _selectedCurrency = product.currency;
        _selectedBrand = product.brand;
        _selectedCategory = product.category;
        _isNewArrival = product.isNewArrival;
        _isBestseller = product.isBestseller;
        _isOnSale = product.isOnSale;
        _discountController.text = product.discountPercentage.toString();
        _skuController.text = product.sku ?? '';
        _manufacturerController.text = product.manufacturer;
        _productBrandController.text = product.productBrand ?? '';
        _selectedImages
          ..clear()
          ..addAll(product.images.where((url) => url.trim().isNotEmpty).map(ProductImageEntry.remote));
        _isPublishing = false;
      });
    } catch (e) {
      AppLogger.error('Error loading product: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load product: $e'),
            backgroundColor: Colors.red,
          ),
        );
        Navigator.of(context).pop();
      }
    }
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
      _specificationsController,
      _priceController,
      _stockController,
      _skuController,
      _manufacturerController,
      _productBrandController,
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

  Future<void> _loadBrandCategoryOptions() async {
    setState(() {
      _isLoadingBrandCategory = true;
    });

    const homeBrands = CatalogTaxonomy.primaryCategories;

    try {
      // Always show home brands - they are the primary catalog structure
      _availableBrands = homeBrands;

      if (_selectedBrand != null && _selectedBrand!.isNotEmpty) {
        await _loadCategoriesForBrand(_selectedBrand!);
      }
    } catch (e) {
      AppLogger.debug('Failed to load brand/category options: $e');
      if (!mounted) return;
      _availableBrands = homeBrands;
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingBrandCategory = false;
          _availableBrands =
              _availableBrands.isEmpty ? homeBrands : _availableBrands;
        });
      }
    }
  }

  Future<void> _loadCategoriesForBrand(String brand) async {
    try {
      final service = ref.read(productServiceProvider);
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
      setState(() {
        _availableCategories = CatalogTaxonomy.subcategoriesFor(brand);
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

    // The name is prefilled from the seller, so use the remaining form fields
    // to determine whether the seller has already started a new listing.
    if (_descriptionController.text.isNotEmpty ||
        _priceController.text.isNotEmpty) {
      return;
    }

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
                    color: AppDesignSystem.surfaceVariant,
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
                        style: TextStyle(fontSize: 12, color: AppDesignSystem.onSurfaceVariant),
                      ),
                      if (lastDraft.completionPercentage > 0) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: LinearProgressIndicator(
                                value: lastDraft.completionPercentage / 100,
                                backgroundColor: AppDesignSystem.outlineVariant,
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
                  backgroundColor: AppDesignSystem.primary,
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
    final normalizedDraftBrand = CatalogTaxonomy.normalizePrimary(
      (draft.brand ?? '').replaceAll('_', ' '),
    );

    setState(() {
      _draftId = draft.id;
      _nameController.text = draft.name.trim();
      _manufacturerController.text = draft.manufacturer?.trim() ?? '';
      _descriptionController.text = draft.description;
      _specificationsController.text = draft.specifications.join('\n');
      _priceController.text = draft.price ?? '';
      if (normalizedDraftBrand.isNotEmpty &&
          _availableBrands.contains(normalizedDraftBrand)) {
        _selectedBrand = normalizedDraftBrand;
      } else if (normalizedDraftBrand.isNotEmpty) {
        _selectedBrand = 'OTHERS';
      }
      _skuController.text = draft.sku ?? '';
      _stockController.text = draft.stock ?? '';
      _selectedAvailabilityStatus = draft.availabilityStatus;
      _discountController.text = draft.discount ?? '';
      _isNewArrival = draft.isNewArrival;
      _isBestseller = draft.isBestseller;
      _isOnSale = draft.isOnSale;

      // Note: Variants with images cannot be fully restored from JSON
      // as XFile requires file paths. This would need additional implementation
      // for image persistence if needed.
    });

    if (_selectedBrand != null) {
      _loadCategoriesForBrand(_selectedBrand!);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Draft recovered successfully!'),
          backgroundColor: AppDesignSystem.success,
        ),
      );
    }
  }

  /// Create a draft from current form state
  ProductDraft _createDraftFromCurrentState() {
    // Calculate completion percentage
    var completedFields = 0;
    const totalRequiredFields = 5; // name, description, price, category, subcategory

    if (_nameController.text.isNotEmpty) completedFields++;
    if (_descriptionController.text.isNotEmpty) completedFields++;
    if (_priceController.text.isNotEmpty) completedFields++;
    if (_effectiveBrand() != null) {
      completedFields++;
    }
    if (_effectiveCategory() != null) completedFields++;

    final completionPercentage = (completedFields / totalRequiredFields * 100)
        .clamp(0.0, 100.0);

    return ProductDraft(
      id: _draftId ?? const Uuid().v4(),
      name: _nameController.text,
      description: _descriptionController.text,
      specifications: _specificationsController.text.split('\n').map((line) => line.trim()).where((line) => line.isNotEmpty).toList(),
      price: _priceController.text.isNotEmpty ? _priceController.text : null,
      brand: _selectedBrand,
      manufacturer:
          _manufacturerController.text.isNotEmpty
              ? _manufacturerController.text
              : null,
      sku: _skuController.text.isNotEmpty ? _skuController.text : null,
      stock: _stockController.text.isNotEmpty ? _stockController.text : null,
      availabilityStatus: _selectedAvailabilityStatus,
      discount:
          _discountController.text.isNotEmpty ? _discountController.text : null,
      isNewArrival: _isNewArrival,
      isBestseller: _isBestseller,
      isOnSale: _isOnSale,
      variants: const [],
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
    return _selectedBrand;
  }

  String? _effectiveCategory() {
    return _selectedCategory;
  }

  String _resolveSubmittedBrand() {
    final value = _effectiveBrand();
    if (value == null || value.trim().isEmpty) {
      return 'OTHERS';
    }
    return value.replaceAll('_', ' ').trim().toUpperCase();
  }

  String _resolveSubmittedCategory() {
    final value = _effectiveCategory();
    if (value == null || value.trim().isEmpty) {
      return 'GENERAL';
    }
    return value.replaceAll('_', ' ').trim().toUpperCase();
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

    // Step 2: Product images
    if (_selectedImages.isNotEmpty) {
      completed++;
    }

    // Step 3: Preview (all complete)
    if (_isProductValid()) {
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
      case 2: // Product images
        return _selectedImages.isNotEmpty;
      case 3: // Preview
        return _isProductValid();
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
    if (completed == 2) return 'Upload product photos';
    if (completed == 3) return 'Review product preview';
    if (completed == total) return 'Ready to publish! Review your product';
    return 'Keep going! You\'re making progress';
  }

  String _getStepSubtitle(int step) {
    switch (step) {
      case 0:
        return 'Add the product details customers need to understand the item.';
      case 1:
        return 'Set the price, currency, and selling strategy.';
      case 2:
        return 'Upload clear photos and make the listing visual.';
      case 3:
        return 'Review the final listing before you save or publish.';
      default:
        return 'Complete each step to publish your product.';
    }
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

  Widget _buildSectionHeading({
    required IconData icon,
    required String title,
    required String step,
    String? trailing,
  }) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppDesignSystem.warmGold.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: AppDesignSystem.warmGold, size: 21),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                  color: AppDesignSystem.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'STEP $step',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppDesignSystem.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppDesignSystem.surfaceContainer,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text(
              trailing,
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCompactStepIndicator() {
    final steps = [
      {'icon': Icons.info_outline, 'label': 'Basic Info', 'step': 0},
      {'icon': Icons.attach_money, 'label': 'Price', 'step': 1},
      {'icon': Icons.photo_library_outlined, 'label': 'Photos', 'step': 2},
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
                        width: 34,
                        height: 34,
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
                          size: 17,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        step['label'] as String,
                        style: TextStyle(
                          fontSize: 11,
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
    _specificationsController.dispose();
    _priceController.dispose();
    _styleController.dispose();
    // _countInStockController removed
    _discountController.dispose();
    _skuController.dispose();
    // material controller removed

    // Enhanced product information controllers
    _manufacturerController.dispose();
    _productBrandController.dispose();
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

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppDesignSystem.background,
          appBar: AppBar(
            flexibleSpace: MudayGlassSurface(
              borderRadius: 0,
              blur: 18,
              tintOpacity: 0.0,
              borderOpacity: 0.22,
              shadow: false,
              child: const SizedBox.expand(),
            ),
            elevation: 0,
            scrolledUnderElevation: 0,
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            foregroundColor: AppDesignSystem.onBackground,
            title: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Add a product',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -0.3),
                ),
                Text(
                  'Build a polished listing for the MUDAY marketplace',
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
            decoration: BoxDecoration(color: AppDesignSystem.surface.withValues(alpha: 0.30)),
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: AppDesignSystem.getResponsivePadding(context).left,
                  vertical: 20,
                ),
                child: Column(
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 960),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: AppDesignSystem.surface,
                                borderRadius: BorderRadius.circular(20),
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
                                          style: TextStyle(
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
                                  const SizedBox(height: 6),
                                  Text(
                                    _getStepSubtitle(_currentStep),
                                    style: TextStyle(
                                      fontSize: 12,
                                      height: 1.4,
                                      color: AppDesignSystem.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: LinearProgressIndicator(
                                      minHeight: 5,
                                      value: (_currentStep + 1) / totalSteps,
                                      backgroundColor: AppDesignSystem.surfaceContainer,
                                      valueColor: AlwaysStoppedAnimation<Color>(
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
                            if (_currentStep == 2) _buildImagesSection(),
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
                    if (WebLayout.isDesktopWeb(context)) ...[
                      const SizedBox(height: 48),
                      const WebFooter(),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_isPublishing) _buildPublishingOverlay(context),
      ],
    );
  }

  Widget _buildPublishingOverlay(BuildContext context) {
    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.45),
        child: Center(
          child: Container(
            width: (MediaQuery.sizeOf(context).width - 48).clamp(180.0, 360.0).toDouble(),
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppDesignSystem.surface.withValues(alpha: 0.68),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.28)),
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(16),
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
                  padding: const EdgeInsets.symmetric(vertical: 13),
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
                padding: const EdgeInsets.symmetric(vertical: 13),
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(16),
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
          // Action buttons adapt to the width available inside the form card.
          LayoutBuilder(
            builder: (context, constraints) {
              final draftsButton = IconButton(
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
              );
              final saveButton = OutlinedButton.icon(
                onPressed: _saveAsDraft,
                icon: const Icon(Icons.save_outlined, size: 18),
                label: const Text('Save Draft'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              );
              final publishButton = ElevatedButton.icon(
                onPressed: (_isProductValid() && !_isPublishing)
                    ? _submitProduct
                    : null,
                icon: _isPublishing
                    ? SizedBox(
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
                  minimumSize: const Size(0, 48),
                  backgroundColor: AppDesignSystem.primary,
                  foregroundColor: AppDesignSystem.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              );

              if (constraints.maxWidth < 420) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        draftsButton,
                        const SizedBox(width: 8),
                        Expanded(child: saveButton),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(width: double.infinity, child: publishButton),
                  ],
                );
              }

              return Row(
                children: [
                  draftsButton,
                  const SizedBox(width: 12),
                  Expanded(child: saveButton),
                  const SizedBox(width: 12),
                  Expanded(flex: 2, child: publishButton),
                ],
              );
            },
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
    return MudayGlassSurface(
      borderRadius: 22,
      blur: 16,
      tintOpacity: 0.72,
      borderOpacity: 0.48,
      shadow: false,
      padding: EdgeInsets.zero,
      child: TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 400),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Container(
            decoration: BoxDecoration(
              color: AppDesignSystem.surface.withValues(alpha: 0.68),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.28)),
              boxShadow: [
                BoxShadow(
                  color: AppDesignSystem.shadow.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Padding(
              padding: EdgeInsets.all(WebLayout.isDesktopWeb(context) ? 24 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionHeading(
                    icon: Icons.attach_money,
                    title: 'Pricing & inventory',
                    step: '02 / 04',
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

                  EnhancedTextFormField(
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
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedAvailabilityStatus,
                    decoration: const InputDecoration(
                      labelText: 'Availability',
                      helperText: 'Tell buyers whether the item is currently available.',
                      prefixIcon: Icon(Icons.inventory_2_outlined),
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'available', child: Text('Available')),
                      DropdownMenuItem(value: 'limited', child: Text('Limited quantity')),
                      DropdownMenuItem(value: 'out_of_stock', child: Text('Out of stock')),
                      DropdownMenuItem(value: 'sold', child: Text('Sold')),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _selectedAvailabilityStatus = value;
                        _hasUnsavedChanges = true;
                        if (value == 'out_of_stock' || value == 'sold') {
                          _stockController.clear();
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  _buildResponsiveFormPair(
                    first: EnhancedTextFormField(
                      controller: _stockController,
                      label: 'Quantity available',
                      hint: 'Optional, e.g. 10',
                      helperText: _selectedAvailabilityStatus == 'limited'
                          ? 'Enter the number of items available.'
                          : 'Leave blank if you do not want to specify an exact quantity.',
                      prefixIcon: const Icon(Icons.numbers_outlined),
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: (value) {
                        if (_selectedAvailabilityStatus == 'limited' &&
                            (value == null || value.trim().isEmpty)) {
                          return 'Enter the limited quantity available';
                        }
                        if (_selectedAvailabilityStatus == 'available' &&
                            value != null &&
                            value.trim().isNotEmpty &&
                            (int.tryParse(value.trim()) ?? 0) <= 0) {
                          return 'Enter a positive quantity or leave it blank.';
                        }
                        if (_selectedAvailabilityStatus == 'limited' &&
                            (int.tryParse(value?.trim() ?? '') ?? 0) <= 0) {
                          return 'Enter a quantity greater than zero.';
                        }
                        return ProductFormValidators.validateStock(value);
                      },
                      required: _selectedAvailabilityStatus == 'limited',
                      readOnly: _selectedAvailabilityStatus == 'out_of_stock' ||
                          _selectedAvailabilityStatus == 'sold',
                    ),
                    second: EnhancedTextFormField(
                      controller: _discountController,
                      label: 'Discount (%)',
                      hint: 'Optional: 0 to 100',
                      helperText: ProductFormValidators.getValidationHint(
                        'discount',
                      ),
                      prefixIcon: const Icon(Icons.percent_outlined),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d+\.?\d{0,2}'),
                        ),
                      ],
                      validator: ProductFormValidators.validateDiscount,
                      required: false,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    )
     );
  }

  Widget _buildBasicInfoSection() {
    return MudayGlassSurface(
      borderRadius: 22,
      blur: 16,
      tintOpacity: 0.72,
      borderOpacity: 0.48,
      shadow: false,
      padding: EdgeInsets.zero,
      child: TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 400),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Container(
            decoration: BoxDecoration(
              color: AppDesignSystem.surface.withValues(alpha: 0.68),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.28)),
              boxShadow: [
                BoxShadow(
                  color: AppDesignSystem.shadow.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionHeading(
                    icon: Icons.info_outline,
                    title: 'Product details',
                    step: '01 / 04',
                  ),
                  const SizedBox(height: 24),

                  // Product title is customer-facing catalogue information.
                  EnhancedTextFormField(
                    controller: _nameController,
                    label: 'Product Name',
                    hint: 'e.g. Handwoven cotton scarf',
                    helperText: 'Use a clear name customers can recognize',
                    prefixIcon: const Icon(Icons.label_outline),
                    keyboardType: TextInputType.text,
                    maxLength: 160,
                    textCapitalization: TextCapitalization.sentences,
                    validator: ProductFormValidators.validateProductName,
                    required: true,
                  ),
                  const SizedBox(height: 16),

                  // Category and subcategory are stored in the legacy product
                  // columns brand and category for backward compatibility.
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                        DropdownButtonFormField<String>(
                          initialValue: _selectedBrand,
                          decoration: InputDecoration(
                            labelText: 'Category *',
                            hintText: 'Select product category',
                            helperText: 'Choose the main product category',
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
                          ],
                          onChanged: (value) async {
                            setState(() {
                              _selectedBrand = value;
                              _selectedCategory = null;
                              _availableCategories = const [];
                            });

                            if (value != null && value.isNotEmpty) {
                              await _loadCategoriesForBrand(value);
                            }
                          },
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Category is required';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedCategory,
                          decoration: const InputDecoration(
                            labelText: 'Subcategory *',
                            hintText: 'Select a subcategory',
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
                          ],
                          onChanged: (value) {
                            setState(() {
                              _selectedCategory = value;
                            });
                          },
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Subcategory is required';
                            }
                            return null;
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  EnhancedTextFormField(
                    controller: _productBrandController,
                    label: 'Product brand (optional)',
                    hint: 'Enter the actual brand name, if applicable',
                    helperText: 'Leave blank for handmade, unbranded, or locally made products.',
                    prefixIcon: const Icon(Icons.sell_outlined),
                    keyboardType: TextInputType.text,
                    maxLength: 120,
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 16),

                  EnhancedTextFormField(
                    controller: _specificationsController,
                    label: 'Product specifications (optional)',
                    hint: 'Size: M; Colour: Black; Material: Cotton',
                    helperText: 'One key: value detail per line. Add only attributes relevant to this product.',
                    prefixIcon: const Icon(Icons.tune_outlined),
                    keyboardType: TextInputType.multiline,
                    minLines: 3,
                    maxLines: 6,
                    maxLength: 1500,
                    textCapitalization: TextCapitalization.sentences,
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
                ],
              ),
            ),
          ),
        );
      },
    )
     );
  }

  Widget _buildImagesSection() {
    return MudayGlassSurface(
      borderRadius: 22,
      blur: 16,
      tintOpacity: 0.72,
      borderOpacity: 0.48,
      shadow: false,
      padding: EdgeInsets.zero,
      child: TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 400),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Container(
            decoration: BoxDecoration(
              color: AppDesignSystem.surface.withValues(alpha: 0.68),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.28)),
              boxShadow: [
                BoxShadow(
                  color: AppDesignSystem.shadow.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionHeading(
                    icon: Icons.photo_library_outlined,
                    title: 'Product photography',
                    step: '03 / 04',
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
                            'Add clear photos of your product. The first photo will be the main image shown to buyers.',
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
                  EnhancedImageUploader(
                    images: _selectedImages,
                    onImagesChanged: (images) {
                      setState(() {
                        _selectedImages
                          ..clear()
                          ..addAll(images);
                        _hasUnsavedChanges = true;
                        _updateFormProgress();
                      });
                    },
                    maxImages: 8,
                    title: 'Product Photos',
                  ),
                ],
              ),
            ),
          ),
        );
      },
    )
     );
  }

  Widget _buildVariantsSection() {
    return MudayGlassSurface(
      borderRadius: 22,
      blur: 16,
      tintOpacity: 0.72,
      borderOpacity: 0.48,
      shadow: false,
      padding: EdgeInsets.zero,
      child: TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 400),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Container(
            decoration: BoxDecoration(
              color: AppDesignSystem.surface.withValues(alpha: 0.68),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.28)),
              boxShadow: [
                BoxShadow(
                  color: AppDesignSystem.shadow.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionHeading(
                    icon: Icons.preview_outlined,
                    title: 'Preview & validation',
                    step: '04 / 04', trailing: '${_selectedImages.length} photos',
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
    )
     );
  }

  /// Build live product preview using ProductCard
  Widget _buildProductPreview() {
    // Need at least name and one image to show preview
    if (_nameController.text.isEmpty || _selectedImages.isEmpty) {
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
                'Fill in product details and upload photos to see how it will look to customers',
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
                  child: Text(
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
            stockCount: int.tryParse(_stockController.text) ?? -1,
            availabilityStatus: _selectedAvailabilityStatus,
            images: _selectedImages.where((item) => !item.isRemote).map((item) => item.file!).toList(),
            isFullScreen: false,
            currency: _selectedCurrency,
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
    final hasImages = _selectedImages.isNotEmpty;

    final isValid =
        hasBasicInfo && hasValidPrice && hasBrand && hasCategory && hasImages;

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
          width: 1,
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isValid
                          ? 'Product Ready to Publish!'
                          : 'Product Validation',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color:
                            isValid
                                ? AppDesignSystem.success
                                : AppDesignSystem.warning,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isValid
                          ? 'Everything is complete. You can publish now.'
                          : 'Tap any item below to jump to the missing step.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppDesignSystem.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildValidationItem(
            'Basic Information',
            hasBasicInfo,
            'Product name and description required',
            step: 0,
          ),
          _buildValidationItem(
            'Valid Price',
            hasValidPrice,
            'Price must be a valid number',
            step: 1,
          ),
          _buildValidationItem(
            'Category Selected',
            hasBrand,
            'Select a product category',
            step: 0,
          ),
          _buildValidationItem(
            'Subcategory Selected',
            hasCategory,
            'Select a subcategory under the selected category',
            step: 0,
          ),
          _buildValidationItem(
            'Product Photos',
            hasImages,
            'At least one product photo is required',
            step: 2,
          ),
        ],
      ),
    );
  }

  /// Build individual validation item
  Widget _buildValidationItem(
    String label,
    bool isValid,
    String requirement, {
    int? step,
  }) {
    final content = Padding(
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
                    style: TextStyle(
                      fontSize: 12,
                      color: AppDesignSystem.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          if (step != null && !isValid)
            Icon(
              Icons.arrow_forward_ios,
              size: 12,
              color: AppDesignSystem.onSurfaceVariant,
            ),
        ],
      ),
    );

    if (step == null || isValid) {
      return content;
    }

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => _goToStep(step),
      child: content,
    );
  }

  // variant methods removed

  /// Generate a unique SKU based on product details and timestamp
  String _generateUniqueSKU() {
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    String safePrefix(String input, String fallback) {
      final normalized = input.trim();
      if (normalized.isEmpty) return fallback;
      final maxLen = normalized.length >= 3 ? 3 : normalized.length;
      return normalized.substring(0, maxLen).toUpperCase();
    }

    final brandPrefix = safePrefix(_selectedBrand ?? '', 'PRD');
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

    // Validate that at least one image has been selected
    if (_selectedImages.isEmpty) {
      if (kDebugMode) {
        AppLogger.debug('❌ No product images selected');
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please upload at least one product photo'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (kDebugMode) {
      debugPrint(
        '✅ Starting product submission with ${_selectedImages.length} images',
      );
    }

    if (mounted) {
      setState(() {
        _isPublishing = true;
        _publishingStatusText =
            'Uploading product images and preparing data...';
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

      final managementService = ref.read(productManagementServiceProvider);

      // Upload all product images
      final List<String> imageUrls = [];
      if (mounted) {
        setState(() {
          _publishingStatusText = 'Uploading product images...';
        });
      }
      try {
        for (var i = 0; i < _selectedImages.length; i++) {
          if (_selectedImages[i].isRemote) {
            imageUrls.add(_selectedImages[i].url!);
            continue;
          }
          if (mounted) {
            setState(() {
              _publishingStatusText =
                  'Uploading image ${i + 1}/${_selectedImages.length}...';
            });
          }
          final imageUrl = await managementService.uploadProductImageFromXFile(
            _selectedImages[i].file!,
          );
          imageUrls.add(imageUrl);
        }
      } catch (imageError) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error uploading product images: $imageError'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // Map frontend/ad-hoc form fields to canonical server product fields.
      // Notes/assumptions:
      // - thumbnailUrl is set to the first uploaded image if available
      // - 'isNew' on the form maps to server's 'isNewArrival'
      // - 'occasion' becomes an array on the server
      // - brand is normalized to uppercase and underscores replaced with spaces
      // - category is required by server schema; use a sensible fallback when not provided
      final selectedBrand = _resolveSubmittedBrand();
      final selectedCategory = _resolveSubmittedCategory();

      // originalPrice removed; pricing handled via 'price' and 'discount'

      final parsedStock =
          _selectedAvailabilityStatus == 'out_of_stock' || _selectedAvailabilityStatus == 'sold'
              ? 0
              : (_stockController.text.trim().isNotEmpty
                  ? int.tryParse(_stockController.text.trim())
                  : null);

      final productData = {
        'name': _nameController.text.trim(),
        'description': _descriptionController.text.trim(),
        'specifications': _specificationsController.text.split('\n').map((line) => line.trim()).where((line) => line.isNotEmpty).toList(),
        'price': double.parse(_priceController.text),
        'currency': _selectedCurrency,
        'pricingStrategy': _selectedPricingStrategy,
        'brand': selectedBrand,
        'mainCategory': selectedBrand,
        'subcategory': selectedCategory,
        'productBrand': _productBrandController.text.trim().isEmpty
            ? null
            : _productBrandController.text.trim(),
        'manufacturer':
            _manufacturerController.text.trim().isEmpty
                ? null
                : _manufacturerController.text.trim(),
        'category': selectedCategory,
        'countInStock': parsedStock,
        'availabilityStatus': _selectedAvailabilityStatus,
        'discount':
            _discountController.text.isNotEmpty
                ? double.parse(_discountController.text)
                : null,
        'sku': sku,
        'slug': slug,
        'images': imageUrls,
        'thumbnailUrl': imageUrls.isNotEmpty ? imageUrls.first : null,
        'isNewArrival': _isNewArrival,
        'isBestseller': _isBestseller,
        'isOnSale': _isOnSale,
        'status': 'pending',
      }..removeWhere((key, value) => value == null);

      final notifier = ref.read(productManagementProvider.notifier);
      final product = widget.productId == null
          ? await notifier.addProduct(productData)
          : await notifier.updateProduct(widget.productId!, productData);

      if (product == null) {
        final errorMsg =
            ref.read(productManagementProvider).errorMessage ??
            'Unknown error occurred during upload';
        throw Exception(errorMsg);
      }

      if (mounted) {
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

        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder:
              (dialogContext) => AlertDialog(
                title: Row(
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

        // Clear form after dialog closes but before navigation
        _clearForm();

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
    _manufacturerController.clear();
    _descriptionController.clear();
    _priceController.clear();
    _styleController.clear();
    // countInStock cleared elsewhere or removed
    _discountController.clear();
    _skuController.clear();
    _stockController.clear();
    setState(() {
      _selectedBrand = null;
      _selectedCategory = null;
      _availableCategories = const [];
      _isNewArrival = true;
      _isBestseller = false;
      _isOnSale = false;
      _selectedAvailabilityStatus = 'available';
      _selectedImages.clear();
    });
    _loadBrandCategoryOptions();
  }

  bool _isProductValid() {
    // Use the same field rules as the visible form validators.
    final hasBasicInfo =
        ProductFormValidators.validateProductName(_nameController.text) == null &&
        ProductFormValidators.validateDescription(_descriptionController.text) == null;

    final hasValidPrice =
        ProductFormValidators.validatePrice(_priceController.text) == null;

    final hasValidAvailability =
        _selectedAvailabilityStatus != 'limited' ||
        (_stockController.text.trim().isNotEmpty &&
            (int.tryParse(_stockController.text.trim()) ?? 0) > 0);

    // Brand and category validation
    final hasBrand = _effectiveBrand() != null;
    final hasCategory = _effectiveCategory() != null;

    // Image validation
    final hasImages = _selectedImages.isNotEmpty;

    return hasBasicInfo &&
        hasValidPrice &&
        hasValidAvailability &&
        hasBrand &&
        hasCategory &&
        hasImages;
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
