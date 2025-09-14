import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../presentation/providers/product_management_provider.dart';
import '../../presentation/providers/attribute_provider.dart';
import '../../services/product_management_service.dart';
import '../../../../shared/services/navigation_service.dart';
import '../../../../shared/models/navigation_model.dart';
import '../widgets/addproducts/advanced_color_picker.dart';
import '../widgets/addproducts/advanced_size_selector.dart';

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
  final _styleController = TextEditingController();
  final _countInStockController = TextEditingController();
  final _discountController = TextEditingController();
  final _skuController = TextEditingController();
  final _metaDescriptionController = TextEditingController();
  final _materialController = TextEditingController();

  // Enhanced product information controllers
  final _brandController = TextEditingController();
  final _manufacturerController = TextEditingController();
  final _modelNumberController = TextEditingController();
  final _weightController = TextEditingController();
  final _lengthController = TextEditingController();
  final _widthController = TextEditingController();
  final _heightController = TextEditingController();
  final _warrantyController = TextEditingController();
  final _originCountryController = TextEditingController();
  final _minOrderQuantityController = TextEditingController();

  // Product details controllers
  final _technicalDetailsController = TextEditingController();
  final _powerRequirementsController = TextEditingController();
  final _operatingTempController = TextEditingController();
  final _storageTempController = TextEditingController();
  final _certificationsController = TextEditingController();
  final _safetyStandardsController = TextEditingController();
  final _environmentalController = TextEditingController();
  final _qualityStandardsController = TextEditingController();
  final _keyFeaturesController = TextEditingController();
  final _performanceController = TextEditingController();
  final _compatibilityController = TextEditingController();
  final _accessoriesController = TextEditingController();
  final _careInstructionsController = TextEditingController();
  final _maintenanceController = TextEditingController();
  final _cleaningController = TextEditingController();
  final _storageInstructionsController = TextEditingController();

  // Inventory management controllers
  final _lowStockThresholdController = TextEditingController();
  final _reorderPointController = TextEditingController();
  final _reorderQuantityController = TextEditingController();
  final _supplierController = TextEditingController();
  final _supplierContactController = TextEditingController();
  final _batchNumberController = TextEditingController();
  final _lotNumberController = TextEditingController();
  final _expirationDateController = TextEditingController();
  final _storageLocationController = TextEditingController();
  final _warehouseController = TextEditingController();
  final _shelfLocationController = TextEditingController();

  // SEO and Marketing controllers
  final _seoTitleController = TextEditingController();
  final _seoKeywordsController = TextEditingController();
  final _urlSlugController = TextEditingController();
  final _socialMediaTitleController = TextEditingController();
  final _socialMediaDescriptionController = TextEditingController();
  final _promotionalTagsController = TextEditingController();
  final _searchTagsController = TextEditingController();

  // Advanced pricing controllers
  final _originalPriceController = TextEditingController();
  final _wholeSalePriceController = TextEditingController();
  final _bulkPrice1Controller = TextEditingController();
  final _bulkQuantity1Controller = TextEditingController();
  final _bulkPrice2Controller = TextEditingController();
  final _bulkQuantity2Controller = TextEditingController();
  final _bulkPrice3Controller = TextEditingController();
  final _bulkQuantity3Controller = TextEditingController();
  final _taxRateController = TextEditingController();

  // Shipping and logistics controllers
  final _shippingClassController = TextEditingController();
  final _handlingTimeController = TextEditingController();
  final _packagingInstructions = TextEditingController();
  final _shippingRestrictions = TextEditingController();
  final _deliveryOptions = TextEditingController();
  final _shippingCostController = TextEditingController();
  final _freeShippingThreshold = TextEditingController();

  // Multi-category selection
  String? _selectedPrimaryCategory;
  String? _selectedSecondaryCategory;
  List<String> _selectedSecondaryCategories =
      []; // Multiple secondary categories
  List<String> _selectedVisibilityCategories =
      []; // Categories where seller appears
  List<String> _selectedCrossCategoryTags =
      []; // Tags for cross-category discovery
  bool _isFeatured = false; // Featured product flag

  // Enhanced product properties
  String _selectedCondition = 'new';
  String _selectedWeightUnit = 'kg';
  String _selectedDimensionUnit = 'cm';
  bool _isDigitalProduct = false;
  bool _requiresShipping = true;
  bool _isTaxable = true;

  // SEO and Marketing properties
  bool _enableRichSnippets = true;
  bool _includeInSitemap = true;
  bool _enableSocialSharing = true;

  // Advanced pricing properties
  String _selectedCurrency = 'ETB';
  String _selectedPricingStrategy = 'fixed';
  bool _enableBulkPricing = false;
  bool _enableWholesalePricing = false;
  bool _applyTax = true;

  // Shipping and logistics properties
  String _selectedShippingClass = 'standard';
  bool _enableFreeShipping = false;
  bool _requiresSignature = false;
  bool _allowPickup = false;
  bool _expressShippingAvailable = false;

  // Category data
  List<CatalogItem> _primaryCategories = [];
  List<CatalogItem> _secondaryCategories = [];
  List<CatalogItem> _allCategories =
      []; // All categories for visibility selection
  bool _isLoadingCategories = false;

  // Non-attribute product properties (managed locally)
  List<String> _selectedTags = [];
  List<String> _selectedOccasions = [];
  final List<String> _selectedKeywords = [];
  final List<String> _specifications = [];
  final List<XFile> _selectedImages =
      []; // Changed from File to XFile for web compatibility

  // UI state
  bool _isGeneratingVariants = false;

  // UI state
  bool _isLoading = false;
  bool _showAdvancedFields =
      false; // Predefined options for non-attribute fields

  // Progress tracking and auto-save
  double _formProgress = 0.0;
  bool _isAutoSaving = false;
  bool _hasUnsavedChanges = false;
  Timer? _autoSaveTimer;
  final List<String> _availableTags = [
    'trending',
    'new-arrival',
    'bestseller',
    'sale',
    'limited-edition',
    'casual',
    'formal',
    'party',
    'work',
    'weekend',
    'vacation',
    'comfortable',
    'stylish',
    'elegant',
    'sporty',
    'classic',
  ];

  final List<String> _availableOccasions = [
    'Casual',
    'Work',
    'Party',
    'Date Night',
    'Wedding',
    'Vacation',
    'Sports',
    'Formal',
    'Weekend',
    'Holiday',
    'Business',
  ];

  Future<void> _loadPrimaryCategories() async {
    setState(() => _isLoadingCategories = true);
    try {
      final categories = await NavigationService.getPrimaryCategories();
      setState(() {
        _primaryCategories = categories;
        _isLoadingCategories = false;
      });
    } catch (e) {
      setState(() => _isLoadingCategories = false);
    }
  }

  Future<void> _loadSecondaryCategories(String primaryCategory) async {
    setState(() => _isLoadingCategories = true);
    try {
      final categories = await NavigationService.getSecondaryCategories(
        primaryCategory,
      );
      setState(() {
        _secondaryCategories = categories;
        _isLoadingCategories = false;
      });
    } catch (e) {
      setState(() => _isLoadingCategories = false);
    }
  }

  Future<void> _loadAllCategories() async {
    try {
      final primaryCategories = await NavigationService.getPrimaryCategories();
      final allCategories = <CatalogItem>[];

      // Add primary categories
      allCategories.addAll(primaryCategories);

      // Load secondary categories for each primary category
      for (final primary in primaryCategories) {
        try {
          final secondaries = await NavigationService.getSecondaryCategories(
            primary.id,
          );
          allCategories.addAll(secondaries);
        } catch (e) {
          // Continue loading other categories if one fails
        }
      }

      setState(() {
        _allCategories = allCategories;
      });
    } catch (e) {
      // Handle error loading categories
    }
  }

  @override
  void initState() {
    super.initState();
    _loadPrimaryCategories();
    _loadAllCategories(); // Load all categories for multi-selection
    // Load default category attributes (if any default category is available)
    // This will ensure colors are available when the widget first loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Load attributes for 'all' category by default to show standard colors
      ref
          .read(categoryAttributesProvider.notifier)
          .loadCategoryAttributes('all');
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
      _skuController,
      _metaDescriptionController,
      _brandController,
      _manufacturerController,
      _modelNumberController,
      _weightController,
      _lengthController,
      _widthController,
      _heightController,
      _warrantyController,
      _originCountryController,
      _minOrderQuantityController,
      _technicalDetailsController,
      _powerRequirementsController,
      _operatingTempController,
      _storageTempController,
      _certificationsController,
      _safetyStandardsController,
      _environmentalController,
      _qualityStandardsController,
      _keyFeaturesController,
      _performanceController,
      _compatibilityController,
      _accessoriesController,
      _careInstructionsController,
      _maintenanceController,
      _cleaningController,
      _storageInstructionsController,
      _lowStockThresholdController,
      _reorderPointController,
      _reorderQuantityController,
      _supplierController,
      _supplierContactController,
      _seoTitleController,
      _seoKeywordsController,
      _urlSlugController,
      _socialMediaTitleController,
      _socialMediaDescriptionController,
      _promotionalTagsController,
      _searchTagsController,
      _originalPriceController,
      _wholeSalePriceController,
      _bulkPrice1Controller,
      _bulkQuantity1Controller,
      _bulkPrice2Controller,
      _bulkQuantity2Controller,
      _bulkPrice3Controller,
      _bulkQuantity3Controller,
      _taxRateController,
      _shippingClassController,
      _handlingTimeController,
      _packagingInstructions,
      _shippingRestrictions,
      _deliveryOptions,
      _shippingCostController,
      _freeShippingThreshold,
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
    if (_brandController.text.isNotEmpty) completedFields++;
    if (_manufacturerController.text.isNotEmpty) completedFields++;
    if (_modelNumberController.text.isNotEmpty) completedFields++;
    if (_weightController.text.isNotEmpty) completedFields++;
    if (_lengthController.text.isNotEmpty) completedFields++;
    if (_widthController.text.isNotEmpty) completedFields++;
    if (_heightController.text.isNotEmpty) completedFields++;
    if (_warrantyController.text.isNotEmpty) completedFields++;
    if (_originCountryController.text.isNotEmpty) completedFields++;
    if (_minOrderQuantityController.text.isNotEmpty) completedFields++;

    // Check product details
    if (_technicalDetailsController.text.isNotEmpty) completedFields++;
    if (_powerRequirementsController.text.isNotEmpty) completedFields++;
    if (_operatingTempController.text.isNotEmpty) completedFields++;
    if (_storageTempController.text.isNotEmpty) completedFields++;
    if (_certificationsController.text.isNotEmpty) completedFields++;
    if (_safetyStandardsController.text.isNotEmpty) completedFields++;

    // Check inventory
    if (_countInStockController.text.isNotEmpty) completedFields++;
    if (_lowStockThresholdController.text.isNotEmpty) completedFields++;
    if (_reorderPointController.text.isNotEmpty) completedFields++;
    if (_supplierController.text.isNotEmpty) completedFields++;

    // Check SEO
    if (_seoTitleController.text.isNotEmpty) completedFields++;
    if (_seoKeywordsController.text.isNotEmpty) completedFields++;
    if (_urlSlugController.text.isNotEmpty) completedFields++;

    // Check pricing
    if (_originalPriceController.text.isNotEmpty) completedFields++;
    if (_taxRateController.text.isNotEmpty) completedFields++;

    // Check shipping
    if (_handlingTimeController.text.isNotEmpty) completedFields++;
    if (_packagingInstructions.text.isNotEmpty) completedFields++;

    // Check categories and colors
    if (_selectedPrimaryCategory != null) completedFields++;
    if (_selectedSecondaryCategories.isNotEmpty) completedFields++;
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
      // Simulate saving to local storage or draft
      await Future.delayed(const Duration(milliseconds: 500));

      // Here you would typically save to local storage or send a draft to server
      // For now, we'll just mark changes as saved
      _hasUnsavedChanges = false;
    } catch (e) {
      print('Auto-save failed: $e');
    } finally {
      setState(() {
        _isAutoSaving = false;
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _styleController.dispose();
    _countInStockController.dispose();
    _discountController.dispose();
    _skuController.dispose();
    _metaDescriptionController.dispose();
    _materialController.dispose();

    // Enhanced product information controllers
    _brandController.dispose();
    _manufacturerController.dispose();
    _modelNumberController.dispose();
    _weightController.dispose();
    _lengthController.dispose();
    _widthController.dispose();
    _heightController.dispose();
    _warrantyController.dispose();
    _originCountryController.dispose();
    _minOrderQuantityController.dispose();

    // Product details controllers
    _technicalDetailsController.dispose();
    _powerRequirementsController.dispose();
    _operatingTempController.dispose();
    _storageTempController.dispose();
    _certificationsController.dispose();
    _safetyStandardsController.dispose();
    _environmentalController.dispose();
    _qualityStandardsController.dispose();
    _keyFeaturesController.dispose();
    _performanceController.dispose();
    _compatibilityController.dispose();
    _accessoriesController.dispose();
    _careInstructionsController.dispose();
    _maintenanceController.dispose();
    _cleaningController.dispose();
    _storageInstructionsController.dispose();

    // Inventory management controllers
    _lowStockThresholdController.dispose();
    _reorderPointController.dispose();
    _reorderQuantityController.dispose();
    _supplierController.dispose();
    _supplierContactController.dispose();
    _batchNumberController.dispose();
    _lotNumberController.dispose();
    _expirationDateController.dispose();
    _storageLocationController.dispose();
    _warehouseController.dispose();
    _shelfLocationController.dispose();

    // SEO and Marketing controllers
    _seoTitleController.dispose();
    _seoKeywordsController.dispose();
    _urlSlugController.dispose();
    _socialMediaTitleController.dispose();
    _socialMediaDescriptionController.dispose();
    _promotionalTagsController.dispose();
    _searchTagsController.dispose();

    // Advanced pricing controllers
    _originalPriceController.dispose();
    _wholeSalePriceController.dispose();
    _bulkPrice1Controller.dispose();
    _bulkQuantity1Controller.dispose();
    _bulkPrice2Controller.dispose();
    _bulkQuantity2Controller.dispose();
    _bulkPrice3Controller.dispose();
    _bulkQuantity3Controller.dispose();
    _taxRateController.dispose();

    // Shipping and logistics controllers
    _shippingClassController.dispose();
    _handlingTimeController.dispose();
    _packagingInstructions.dispose();
    _shippingRestrictions.dispose();
    _deliveryOptions.dispose();
    _shippingCostController.dispose();
    _freeShippingThreshold.dispose();

    // Dispose auto-save timer
    _autoSaveTimer?.cancel();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF212121), Color(0xFF424242)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.add_box_rounded, color: Colors.white),
                    const SizedBox(width: 8),
                    const Text(
                      'Add Product',
                      style: TextStyle(color: Colors.white),
                    ),
                    if (_isAutoSaving) ...[
                      const SizedBox(width: 12),
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        'Saving...',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Container(
                  height: 2,
                  child: LinearProgressIndicator(
                    value: _formProgress,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  child:
                      _isLoading
                          ? const SizedBox(
                            key: ValueKey('loading'),
                            width: 28,
                            height: 28,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                          : ElevatedButton(
                            key: const ValueKey('save'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.black,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: _submitProduct,
                            child: const Text(
                              'SAVE',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFF5F5F5), Color(0xFFE0E0E0)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 80, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildBasicInfoSection(),
                const SizedBox(height: 24),
                _buildProductDetailsSection(),
                const SizedBox(height: 24),
                _buildInventoryManagementSection(),
                const SizedBox(height: 24),
                _buildSEOMarketingSection(),
                const SizedBox(height: 24),
                _buildShippingLogisticsSection(),
                const SizedBox(height: 24),
                _buildCategorySection(),
                const SizedBox(height: 24),
                _buildAttributesSection(),
                const SizedBox(height: 24),
                _buildImageSection(),
                const SizedBox(height: 24),
                _buildAdvancedSection(),
                const SizedBox(height: 24),
                _buildProductPreviewSection(),
                const SizedBox(height: 32),
                _buildVariantsSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBasicInfoSection() {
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
                    children: [
                      const Icon(Icons.info_outline, color: Colors.black54),
                      const SizedBox(width: 8),
                      const Text(
                        'Basic Information',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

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
                        child: TextFormField(
                          controller: _brandController,
                          decoration: const InputDecoration(
                            labelText: 'Brand *',
                            hintText: 'Product brand',
                            prefixIcon: Icon(Icons.business_outlined),
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(12),
                              ),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Brand is required';
                            }
                            return null;
                          },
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
                    value: _selectedCondition,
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
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildEnhancedMaterialSelector(),
                  const SizedBox(height: 16),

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
                                  value: _selectedCurrency,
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
                                  value: _selectedPricingStrategy,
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
                              Expanded(
                                child: TextFormField(
                                  controller: _originalPriceController,
                                  decoration: const InputDecoration(
                                    labelText: 'Original Price',
                                    hintText: '0.00',
                                    prefixIcon: Icon(
                                      Icons.price_change_outlined,
                                    ),
                                    filled: true,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.all(
                                        Radius.circular(12),
                                      ),
                                    ),
                                    helperText: 'For displaying discounts',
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
                            controller: _countInStockController,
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

                          // Tax Settings
                          SwitchListTile(
                            title: const Text('Apply Tax'),
                            subtitle: const Text(
                              'Include tax in price calculation',
                            ),
                            value: _applyTax,
                            onChanged: (value) {
                              setState(() {
                                _applyTax = value;
                              });
                            },
                          ),

                          if (_applyTax) ...[
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _taxRateController,
                              decoration: const InputDecoration(
                                labelText: 'Tax Rate (%)',
                                hintText: '15.0',
                                prefixIcon: Icon(Icons.receipt_outlined),
                                suffixText: '%',
                                filled: true,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(12),
                                  ),
                                ),
                                helperText: 'VAT or applicable tax rate',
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

  Widget _buildProductDetailsSection() {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 600),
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
                    children: [
                      const Icon(
                        Icons.inventory_outlined,
                        color: Colors.black54,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Product Details & Specifications',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Technical Specifications
                  _buildSpecificationCard(
                    'Technical Specifications',
                    Icons.engineering_outlined,
                    [
                      _buildSpecField(
                        'Technical Details',
                        'Enter technical specifications',
                        _technicalDetailsController,
                      ),
                      _buildSpecField(
                        'Power Requirements',
                        'e.g., 110-240V AC, 50/60Hz',
                        _powerRequirementsController,
                      ),
                      _buildSpecField(
                        'Operating Temperature',
                        'e.g., 0°C to 40°C',
                        _operatingTempController,
                      ),
                      _buildSpecField(
                        'Storage Temperature',
                        'e.g., -20°C to 60°C',
                        _storageTempController,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Compliance & Certifications
                  _buildSpecificationCard(
                    'Compliance & Certifications',
                    Icons.verified_outlined,
                    [
                      _buildSpecField(
                        'Certifications',
                        'e.g., CE, FCC, UL, ISO',
                        _certificationsController,
                      ),
                      _buildSpecField(
                        'Safety Standards',
                        'e.g., IEC 62368-1',
                        _safetyStandardsController,
                      ),
                      _buildSpecField(
                        'Environmental Compliance',
                        'e.g., RoHS, WEEE',
                        _environmentalController,
                      ),
                      _buildSpecField(
                        'Quality Standards',
                        'e.g., ISO 9001, Six Sigma',
                        _qualityStandardsController,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Performance Characteristics
                  _buildSpecificationCard(
                    'Performance & Features',
                    Icons.speed_outlined,
                    [
                      _buildSpecField(
                        'Key Features',
                        'List main product features',
                        _keyFeaturesController,
                        maxLines: 3,
                      ),
                      _buildSpecField(
                        'Performance Specs',
                        'Speed, capacity, efficiency metrics',
                        _performanceController,
                      ),
                      _buildSpecField(
                        'Compatibility',
                        'Compatible devices/systems',
                        _compatibilityController,
                      ),
                      _buildSpecField(
                        'Included Accessories',
                        'Items included in package',
                        _accessoriesController,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Care & Maintenance
                  _buildSpecificationCard(
                    'Care & Maintenance',
                    Icons.build_outlined,
                    [
                      _buildSpecField(
                        'Care Instructions',
                        'How to care for the product',
                        _careInstructionsController,
                        maxLines: 2,
                      ),
                      _buildSpecField(
                        'Maintenance Schedule',
                        'Recommended maintenance',
                        _maintenanceController,
                      ),
                      _buildSpecField(
                        'Cleaning Instructions',
                        'How to clean the product',
                        _cleaningController,
                      ),
                      _buildSpecField(
                        'Storage Instructions',
                        'Proper storage guidelines',
                        _storageInstructionsController,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSpecificationCard(
    String title,
    IconData icon,
    List<Widget> fields,
  ) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: Colors.black87),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...fields
                .map(
                  (field) => Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: field,
                  ),
                )
                .toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildSpecField(
    String label,
    String hint,
    TextEditingController controller, {
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        filled: true,
        border: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(8)),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      maxLines: maxLines,
    );
  }

  Widget _buildInventoryManagementSection() {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 600),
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
                    children: [
                      const Icon(
                        Icons.warehouse_outlined,
                        color: Colors.black54,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Inventory Management',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Stock Alerts & Thresholds
                  _buildInventoryCard(
                    'Stock Alerts & Thresholds',
                    Icons.notifications_outlined,
                    [
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _lowStockThresholdController,
                              decoration: const InputDecoration(
                                labelText: 'Low Stock Threshold',
                                hintText: '10',
                                prefixIcon: Icon(Icons.warning_outlined),
                                filled: true,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(12),
                                  ),
                                ),
                                helperText:
                                    'Alert when stock drops below this level',
                              ),
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _reorderPointController,
                              decoration: const InputDecoration(
                                labelText: 'Reorder Point',
                                hintText: '20',
                                prefixIcon: Icon(Icons.refresh_outlined),
                                filled: true,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(12),
                                  ),
                                ),
                                helperText:
                                    'Reorder when stock reaches this level',
                              ),
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                            ),
                          ),
                        ],
                      ),
                      TextFormField(
                        controller: _reorderQuantityController,
                        decoration: const InputDecoration(
                          labelText: 'Reorder Quantity',
                          hintText: '100',
                          prefixIcon: Icon(Icons.add_shopping_cart_outlined),
                          filled: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                          helperText: 'Standard quantity to reorder',
                        ),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Supplier Information
                  _buildInventoryCard(
                    'Supplier Information',
                    Icons.business_outlined,
                    [
                      TextFormField(
                        controller: _supplierController,
                        decoration: const InputDecoration(
                          labelText: 'Primary Supplier',
                          hintText: 'Supplier name',
                          prefixIcon: Icon(Icons.storefront_outlined),
                          filled: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                        ),
                      ),
                      TextFormField(
                        controller: _supplierContactController,
                        decoration: const InputDecoration(
                          labelText: 'Supplier Contact',
                          hintText: 'Email or phone number',
                          prefixIcon: Icon(Icons.contact_phone_outlined),
                          filled: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Batch & Lot Tracking
                  _buildInventoryCard(
                    'Batch & Lot Tracking',
                    Icons.qr_code_2_outlined,
                    [
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _batchNumberController,
                              decoration: const InputDecoration(
                                labelText: 'Batch Number',
                                hintText: 'BTC001',
                                prefixIcon: Icon(
                                  Icons.batch_prediction_outlined,
                                ),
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
                              controller: _lotNumberController,
                              decoration: const InputDecoration(
                                labelText: 'Lot Number',
                                hintText: 'LOT001',
                                prefixIcon: Icon(Icons.numbers_outlined),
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
                      TextFormField(
                        controller: _expirationDateController,
                        decoration: const InputDecoration(
                          labelText: 'Expiration Date',
                          hintText: 'YYYY-MM-DD (if applicable)',
                          prefixIcon: Icon(Icons.event_outlined),
                          filled: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                          helperText: 'Leave empty for non-perishable items',
                        ),
                        onTap: () => _selectExpirationDate(),
                        readOnly: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Storage & Location
                  _buildInventoryCard(
                    'Storage & Location',
                    Icons.location_on_outlined,
                    [
                      TextFormField(
                        controller: _warehouseController,
                        decoration: const InputDecoration(
                          labelText: 'Warehouse',
                          hintText: 'Main Warehouse A',
                          prefixIcon: Icon(Icons.warehouse_outlined),
                          filled: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _storageLocationController,
                              decoration: const InputDecoration(
                                labelText: 'Storage Location',
                                hintText: 'Aisle A1',
                                prefixIcon: Icon(Icons.place_outlined),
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
                              controller: _shelfLocationController,
                              decoration: const InputDecoration(
                                labelText: 'Shelf/Bin',
                                hintText: 'Shelf B-01',
                                prefixIcon: Icon(Icons.shelves),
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
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildInventoryCard(String title, IconData icon, List<Widget> fields) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: Colors.black87),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...fields
                .map(
                  (field) => Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: field,
                  ),
                )
                .toList(),
          ],
        ),
      ),
    );
  }

  Future<void> _selectExpirationDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 365)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)), // 10 years
      helpText: 'Select Expiration Date',
    );

    if (picked != null) {
      setState(() {
        _expirationDateController.text =
            '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      });
    }
  }

  Widget _buildSEOMarketingSection() {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 600),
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
                    children: [
                      const Icon(Icons.search_outlined, color: Colors.black54),
                      const SizedBox(width: 8),
                      const Text(
                        'SEO & Marketing Optimization',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Search Engine Optimization
                  _buildSEOCard(
                    'Search Engine Optimization',
                    Icons.trending_up_outlined,
                    [
                      TextFormField(
                        controller: _seoTitleController,
                        decoration: InputDecoration(
                          labelText: 'SEO Title',
                          hintText: 'Optimized title for search engines',
                          prefixIcon: const Icon(Icons.title_outlined),
                          filled: true,
                          border: const OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                          suffixText: '${_seoTitleController.text.length}/60',
                          helperText: 'Recommended: 50-60 characters',
                        ),
                        maxLength: 60,
                        onChanged: (value) => setState(() {}),
                        validator: (value) {
                          if (value != null &&
                              value.isNotEmpty &&
                              value.length < 30) {
                            return 'SEO title should be at least 30 characters';
                          }
                          return null;
                        },
                      ),
                      TextFormField(
                        controller: _metaDescriptionController,
                        decoration: InputDecoration(
                          labelText: 'Meta Description',
                          hintText: 'Brief description for search results',
                          prefixIcon: const Icon(Icons.description_outlined),
                          filled: true,
                          border: const OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                          suffixText:
                              '${_metaDescriptionController.text.length}/160',
                          helperText: 'Recommended: 150-160 characters',
                        ),
                        maxLines: 3,
                        maxLength: 160,
                        onChanged: (value) => setState(() {}),
                        validator: (value) {
                          if (value != null &&
                              value.isNotEmpty &&
                              value.length < 120) {
                            return 'Meta description should be at least 120 characters';
                          }
                          return null;
                        },
                      ),
                      TextFormField(
                        controller: _seoKeywordsController,
                        decoration: const InputDecoration(
                          labelText: 'SEO Keywords',
                          hintText: 'keyword1, keyword2, keyword3',
                          prefixIcon: Icon(Icons.tag_outlined),
                          filled: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                          helperText:
                              'Separate keywords with commas (5-10 keywords recommended)',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // URL & Social Media
                  _buildSEOCard('URL & Social Media', Icons.link_outlined, [
                    TextFormField(
                      controller: _urlSlugController,
                      decoration: InputDecoration(
                        labelText: 'URL Slug',
                        hintText: 'product-friendly-url-name',
                        prefixIcon: const Icon(Icons.link_outlined),
                        prefixText: '/product/',
                        filled: true,
                        border: const OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(12)),
                        ),
                        helperText:
                            'Auto-generated from product name if left empty',
                      ),
                      validator: (value) {
                        if (value != null && value.isNotEmpty) {
                          if (!RegExp(r'^[a-z0-9-]+$').hasMatch(value)) {
                            return 'Only lowercase letters, numbers, and hyphens allowed';
                          }
                        }
                        return null;
                      },
                    ),
                    TextFormField(
                      controller: _socialMediaTitleController,
                      decoration: const InputDecoration(
                        labelText: 'Social Media Title',
                        hintText: 'Engaging title for social sharing',
                        prefixIcon: Icon(Icons.share_outlined),
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(12)),
                        ),
                        helperText:
                            'Title displayed when shared on social media',
                      ),
                      maxLength: 70,
                    ),
                    TextFormField(
                      controller: _socialMediaDescriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Social Media Description',
                        hintText: 'Compelling description for social sharing',
                        prefixIcon: Icon(Icons.campaign_outlined),
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(12)),
                        ),
                        helperText:
                            'Description displayed when shared on social media',
                      ),
                      maxLines: 2,
                      maxLength: 200,
                    ),
                  ]),
                  const SizedBox(height: 16),

                  // Marketing Tags & Promotion
                  _buildSEOCard(
                    'Marketing & Promotion',
                    Icons.local_offer_outlined,
                    [
                      TextFormField(
                        controller: _searchTagsController,
                        decoration: const InputDecoration(
                          labelText: 'Search Tags',
                          hintText: 'trending, popular, bestseller, new',
                          prefixIcon: Icon(Icons.search_outlined),
                          filled: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                          helperText: 'Tags to improve product discoverability',
                        ),
                      ),
                      TextFormField(
                        controller: _promotionalTagsController,
                        decoration: const InputDecoration(
                          labelText: 'Promotional Tags',
                          hintText: 'sale, limited offer, hot deal',
                          prefixIcon: Icon(
                            Icons.local_fire_department_outlined,
                          ),
                          filled: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                          helperText: 'Tags for promotions and special offers',
                        ),
                      ),

                      // Structured Data Toggle
                      Card(
                        elevation: 1,
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'SEO Features',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 12),
                              SwitchListTile(
                                title: const Text('Enable Rich Snippets'),
                                subtitle: const Text(
                                  'Add structured data for better search results',
                                ),
                                value: _enableRichSnippets,
                                onChanged: (value) {
                                  setState(() {
                                    _enableRichSnippets = value;
                                  });
                                },
                              ),
                              SwitchListTile(
                                title: const Text('Include in Sitemap'),
                                subtitle: const Text(
                                  'Add product to XML sitemap',
                                ),
                                value: _includeInSitemap,
                                onChanged: (value) {
                                  setState(() {
                                    _includeInSitemap = value;
                                  });
                                },
                              ),
                              SwitchListTile(
                                title: const Text('Enable Social Sharing'),
                                subtitle: const Text(
                                  'Optimize for social media sharing',
                                ),
                                value: _enableSocialSharing,
                                onChanged: (value) {
                                  setState(() {
                                    _enableSocialSharing = value;
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSEOCard(String title, IconData icon, List<Widget> fields) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: Colors.black87),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...fields
                .map(
                  (field) => Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: field,
                  ),
                )
                .toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildShippingLogisticsSection() {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 600),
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
                    children: [
                      const Icon(
                        Icons.local_shipping_outlined,
                        color: Colors.black54,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Shipping & Logistics',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Shipping Configuration
                  _buildShippingCard(
                    'Shipping Configuration',
                    Icons.settings_outlined,
                    [
                      DropdownButtonFormField<String>(
                        value: _selectedShippingClass,
                        decoration: const InputDecoration(
                          labelText: 'Shipping Class',
                          prefixIcon: Icon(Icons.category_outlined),
                          filled: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'standard',
                            child: Text('Standard Shipping'),
                          ),
                          DropdownMenuItem(
                            value: 'express',
                            child: Text('Express Shipping'),
                          ),
                          DropdownMenuItem(
                            value: 'overnight',
                            child: Text('Overnight Delivery'),
                          ),
                          DropdownMenuItem(
                            value: 'economy',
                            child: Text('Economy Shipping'),
                          ),
                          DropdownMenuItem(
                            value: 'fragile',
                            child: Text('Fragile Items'),
                          ),
                          DropdownMenuItem(
                            value: 'oversized',
                            child: Text('Oversized Items'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              _selectedShippingClass = value;
                            });
                          }
                        },
                      ),
                      TextFormField(
                        controller: _handlingTimeController,
                        decoration: const InputDecoration(
                          labelText: 'Handling Time',
                          hintText: 'e.g., 1-2 business days',
                          prefixIcon: Icon(Icons.schedule_outlined),
                          filled: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                          helperText: 'Time to prepare item for shipping',
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _shippingCostController,
                              decoration: const InputDecoration(
                                labelText: 'Shipping Cost',
                                hintText: '0.00',
                                prefixIcon: Icon(Icons.attach_money),
                                filled: true,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(12),
                                  ),
                                ),
                              ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'^\d+\.?\d{0,2}'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _freeShippingThreshold,
                              decoration: const InputDecoration(
                                labelText: 'Free Shipping Above',
                                hintText: '500.00',
                                prefixIcon: Icon(Icons.card_giftcard_outlined),
                                filled: true,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(12),
                                  ),
                                ),
                              ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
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
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Delivery Options
                  _buildShippingCard(
                    'Delivery Options',
                    Icons.delivery_dining_outlined,
                    [
                      SwitchListTile(
                        title: const Text('Free Shipping Available'),
                        subtitle: const Text(
                          'Offer free shipping for this product',
                        ),
                        value: _enableFreeShipping,
                        onChanged: (value) {
                          setState(() {
                            _enableFreeShipping = value;
                          });
                        },
                      ),
                      SwitchListTile(
                        title: const Text('Express Shipping Available'),
                        subtitle: const Text(
                          'Offer expedited delivery options',
                        ),
                        value: _expressShippingAvailable,
                        onChanged: (value) {
                          setState(() {
                            _expressShippingAvailable = value;
                          });
                        },
                      ),
                      SwitchListTile(
                        title: const Text('In-Store Pickup Available'),
                        subtitle: const Text(
                          'Allow customers to pick up locally',
                        ),
                        value: _allowPickup,
                        onChanged: (value) {
                          setState(() {
                            _allowPickup = value;
                          });
                        },
                      ),
                      SwitchListTile(
                        title: const Text('Signature Required'),
                        subtitle: const Text('Require signature upon delivery'),
                        value: _requiresSignature,
                        onChanged: (value) {
                          setState(() {
                            _requiresSignature = value;
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Packaging & Special Instructions
                  _buildShippingCard(
                    'Packaging & Instructions',
                    Icons.inventory_outlined,
                    [
                      TextFormField(
                        controller: _packagingInstructions,
                        decoration: const InputDecoration(
                          labelText: 'Packaging Instructions',
                          hintText: 'Special packaging requirements',
                          prefixIcon: Icon(Icons.category_outlined),
                          filled: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                          helperText: 'Instructions for warehouse staff',
                        ),
                        maxLines: 2,
                      ),
                      TextFormField(
                        controller: _shippingRestrictions,
                        decoration: const InputDecoration(
                          labelText: 'Shipping Restrictions',
                          hintText:
                              'Countries/regions where shipping is not available',
                          prefixIcon: Icon(Icons.block_outlined),
                          filled: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                          helperText: 'Specify any shipping limitations',
                        ),
                        maxLines: 2,
                      ),
                      TextFormField(
                        controller: _deliveryOptions,
                        decoration: const InputDecoration(
                          labelText: 'Special Delivery Options',
                          hintText: 'White glove, installation, etc.',
                          prefixIcon: Icon(Icons.room_service_outlined),
                          filled: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                          helperText: 'Additional delivery services',
                        ),
                      ),
                    ],
                  ),

                  // Dimensional Weight Info
                  if (_requiresShipping) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.blue[200]!),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: Colors.blue[700],
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Dimensional Weight Calculation',
                                style: TextStyle(
                                  color: Colors.blue[700],
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Shipping cost will be calculated based on both actual weight and dimensional weight (L × W × H ÷ 5000). The higher value will be used for shipping calculations.',
                            style: TextStyle(
                              color: Colors.blue[700],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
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

  Widget _buildShippingCard(String title, IconData icon, List<Widget> fields) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: Colors.black87),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...fields
                .map(
                  (field) => Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: field,
                  ),
                )
                .toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildCategorySection() {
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
                    children: [
                      const Icon(
                        Icons.category_outlined,
                        color: Colors.black54,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Category & Multi-Category Setup',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Primary Category Selection (Required)
                  Card(
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Primary Category (Required)',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Primary Category Dropdown
                          DropdownButtonFormField<String>(
                            decoration: const InputDecoration(
                              labelText: 'Primary Category',
                              border: OutlineInputBorder(),
                              helperText: 'Main category for this product',
                            ),
                            value: _selectedPrimaryCategory,
                            hint: const Text('Select Primary Category'),
                            items:
                                _primaryCategories.map((category) {
                                  return DropdownMenuItem<String>(
                                    value: category.id,
                                    child: Text(category.name),
                                  );
                                }).toList(),
                            onChanged: (value) {
                              setState(() {
                                _selectedPrimaryCategory = value;
                                _selectedSecondaryCategory = null;
                                _secondaryCategories = [];
                              });
                              if (value != null) {
                                _loadSecondaryCategories(value);
                                // Load attributes for the selected category
                                ref
                                    .read(categoryAttributesProvider.notifier)
                                    .loadCategoryAttributes(value);
                                ref
                                    .read(productAttributesProvider.notifier)
                                    .clearSelections();
                              } else {
                                ref
                                    .read(categoryAttributesProvider.notifier)
                                    .clearAttributes();
                              }
                            },
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please select a primary category';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Secondary Category Dropdown
                          DropdownButtonFormField<String>(
                            decoration: const InputDecoration(
                              labelText: 'Secondary Category',
                              border: OutlineInputBorder(),
                              helperText:
                                  'Specific subcategory for this product',
                            ),
                            value: _selectedSecondaryCategory,
                            hint: const Text('Select Secondary Category'),
                            items:
                                _secondaryCategories.map((category) {
                                  return DropdownMenuItem<String>(
                                    value: category.id,
                                    child: Text(category.name),
                                  );
                                }).toList(),
                            onChanged:
                                _selectedPrimaryCategory != null
                                    ? (value) {
                                      setState(() {
                                        _selectedSecondaryCategory = value;
                                      });
                                    }
                                    : null,
                            validator: (value) {
                              // Secondary category is optional - no validation required
                              return null;
                            },
                          ),

                          if (_isLoadingCategories) ...[
                            const SizedBox(height: 16),
                            const Center(child: CircularProgressIndicator()),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Additional Categories (Optional)
                  Card(
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Additional Categories (Optional)',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Select additional categories where this product should also appear',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.black54,
                            ),
                          ),
                          const SizedBox(height: 12),

                          _buildMultiCategorySelector(
                            'Secondary Categories',
                            _allCategories,
                            _selectedSecondaryCategories,
                            (categories) => setState(
                              () => _selectedSecondaryCategories = categories,
                            ),
                            'Add this product to multiple categories',
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Seller Visibility (Optional)
                  Card(
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Seller Visibility Settings (Optional)',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Categories where your seller profile should be discoverable',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.black54,
                            ),
                          ),
                          const SizedBox(height: 12),

                          _buildMultiCategorySelector(
                            'Seller Visibility Categories',
                            _allCategories,
                            _selectedVisibilityCategories,
                            (categories) => setState(
                              () => _selectedVisibilityCategories = categories,
                            ),
                            'Make your store discoverable in these categories',
                          ),

                          const SizedBox(height: 16),

                          // Cross-category tags
                          _buildCrossCategoryTagsField(),

                          const SizedBox(height: 16),

                          // Featured product checkbox
                          Row(
                            children: [
                              Checkbox(
                                value: _isFeatured,
                                onChanged: (value) {
                                  setState(() {
                                    _isFeatured = value ?? false;
                                  });
                                },
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Featured Product',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const Text(
                                      'Mark as featured for priority display',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.black54,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAttributesSection() {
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
                    children: [
                      const Icon(Icons.tune_outlined, color: Colors.black54),
                      const SizedBox(width: 8),
                      const Text(
                        'Product Attributes',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  // Enhanced Color Selection
                  _buildEnhancedColorSelector(),
                  const SizedBox(height: 16),
                  // Enhanced Size Selection
                  _buildEnhancedSizeSelector(),
                  const SizedBox(height: 16),
                  _buildMultiSelectField(
                    'Tags',
                    _availableTags,
                    _selectedTags,
                    (tags) => setState(() => _selectedTags = tags),
                  ),
                  const SizedBox(height: 16),
                  _buildMultiSelectField(
                    'Occasions',
                    _availableOccasions,
                    _selectedOccasions,
                    (occasions) =>
                        setState(() => _selectedOccasions = occasions),
                  ),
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
                            Icons.view_module_outlined,
                            color: Colors.black54,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Product Variants',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      ElevatedButton(
                        onPressed: () {
                          final productAttrs = ref.read(
                            productAttributesProvider,
                          );
                          return (productAttrs.selectedColorIds.isNotEmpty &&
                                  productAttrs.selectedSizeIds.isNotEmpty &&
                                  !_isGeneratingVariants)
                              ? _generateVariants
                              : null;
                        }(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child:
                            _isGeneratingVariants
                                ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                                : const Text('Generate Variants'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Consumer(
                    builder: (context, ref, child) {
                      final generatedVariants = ref.watch(
                        productVariantsProvider,
                      );
                      if (generatedVariants.isEmpty) {
                        return const Text(
                          'Select colors and sizes, then click "Generate Variants" to create product variations.',
                          style: TextStyle(color: Colors.grey),
                        );
                      } else {
                        return Column(
                          children: [
                            Text(
                              '${generatedVariants.length} variants generated',
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 16),
                            ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: generatedVariants.length,
                              itemBuilder: (context, index) {
                                final variant = generatedVariants[index];
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: ListTile(
                                    leading: const Icon(
                                      Icons.widgets_outlined,
                                      color: Colors.black54,
                                    ),
                                    title: Text(
                                      variant.sku.isEmpty
                                          ? 'SKU-${variant.id}'
                                          : variant.sku,
                                    ),
                                    subtitle: Text(
                                      'Color: ${variant.attributes['color']} | Size: ${variant.attributes['size']}',
                                    ),
                                    trailing: Text(
                                      'Stock: ${variant.stock}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        );
                      }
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

  Widget _buildAdvancedSection() {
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
                            Icons.settings_outlined,
                            color: Colors.black54,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Advanced Options',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _showAdvancedFields = !_showAdvancedFields;
                          });
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Text(_showAdvancedFields ? 'Hide' : 'Show'),
                      ),
                    ],
                  ),
                  if (_showAdvancedFields) ...[
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: _discountController,
                      decoration: const InputDecoration(
                        labelText: 'Discount (%)',
                        hintText: '0',
                        prefixIcon: Icon(Icons.percent_outlined),
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(12)),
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
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _skuController,
                      decoration: const InputDecoration(
                        labelText: 'SKU',
                        hintText: 'Product identifier',
                        prefixIcon: Icon(Icons.qr_code_2_outlined),
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _metaDescriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Meta Description',
                        hintText: 'SEO meta description',
                        prefixIcon: Icon(Icons.search_outlined),
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(12)),
                        ),
                      ),
                      maxLines: 2,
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

  Widget _buildMultiSelectField(
    String label,
    List<String> options,
    List<String> selectedItems,
    Function(List<String>) onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8.0,
          runSpacing: 4.0,
          children:
              options.map((option) {
                final isSelected = selectedItems.contains(option);
                return FilterChip(
                  label: Text(option),
                  selected: isSelected,
                  onSelected: (selected) {
                    final newList = List<String>.from(selectedItems);
                    if (selected) {
                      newList.add(option);
                    } else {
                      newList.remove(option);
                    }
                    onChanged(newList);
                  },
                );
              }).toList(),
        ),
      ],
    );
  }

  /// Advanced color selector using server-managed colors and custom colors
  Widget _buildEnhancedColorSelector() {
    final productAttributes = ref.watch(productAttributesProvider);
    final category = _selectedPrimaryCategory ?? 'all';

    return AdvancedColorPicker(
      category: category,
      selectedColorIds: productAttributes.selectedColorIds,
      onSelectionChanged: (List<String> colorIds) {
        // Update the selected colors in the provider
        ref
            .read(productAttributesProvider.notifier)
            .updateSelectedColors(colorIds);
      },
    );
  }

  /// Advanced size selector using server-managed sizes
  Widget _buildEnhancedSizeSelector() {
    final productAttributes = ref.watch(productAttributesProvider);
    final category = _selectedPrimaryCategory ?? 'all';

    return AdvancedSizeSelector(
      category: category,
      selectedSizeIds: productAttributes.selectedSizeIds,
      onSelectionChanged: (List<String> sizeIds) {
        // Update the selected sizes in the provider
        ref
            .read(productAttributesProvider.notifier)
            .updateSelectedSizes(sizeIds);
      },
    );
  }

  /// Advanced material selector using server-managed materials
  Widget _buildEnhancedMaterialSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Material & Specifications',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Card(
          elevation: 1,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                // Material
                TextFormField(
                  controller: _materialController,
                  decoration: const InputDecoration(
                    labelText: 'Material',
                    hintText: 'e.g., Cotton, Polyester, Leather',
                    prefixIcon: Icon(Icons.texture_outlined),
                    filled: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Weight and Dimensions
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _weightController,
                        decoration: const InputDecoration(
                          labelText: 'Weight',
                          hintText: '0.0',
                          prefixIcon: Icon(Icons.scale_outlined),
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
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 1,
                      child: DropdownButtonFormField<String>(
                        value: _selectedWeightUnit,
                        decoration: const InputDecoration(
                          labelText: 'Unit',
                          filled: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'kg', child: Text('kg')),
                          DropdownMenuItem(value: 'g', child: Text('g')),
                          DropdownMenuItem(value: 'lb', child: Text('lb')),
                          DropdownMenuItem(value: 'oz', child: Text('oz')),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              _selectedWeightUnit = value;
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Dimensions
                const Text(
                  'Dimensions (L × W × H)',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _lengthController,
                        decoration: const InputDecoration(
                          labelText: 'Length',
                          hintText: '0.0',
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
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _widthController,
                        decoration: const InputDecoration(
                          labelText: 'Width',
                          hintText: '0.0',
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
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _heightController,
                        decoration: const InputDecoration(
                          labelText: 'Height',
                          hintText: '0.0',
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
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 80,
                      child: DropdownButtonFormField<String>(
                        value: _selectedDimensionUnit,
                        decoration: const InputDecoration(
                          labelText: 'Unit',
                          filled: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'cm', child: Text('cm')),
                          DropdownMenuItem(value: 'm', child: Text('m')),
                          DropdownMenuItem(value: 'in', child: Text('in')),
                          DropdownMenuItem(value: 'ft', child: Text('ft')),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              _selectedDimensionUnit = value;
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Min Order Quantity
                TextFormField(
                  controller: _minOrderQuantityController,
                  decoration: const InputDecoration(
                    labelText: 'Minimum Order Quantity',
                    hintText: '1',
                    prefixIcon: Icon(Icons.shopping_cart_outlined),
                    filled: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                    ),
                    helperText: 'Minimum quantity customers must order',
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (value) {
                    if (value != null && value.isNotEmpty) {
                      final qty = int.tryParse(value);
                      if (qty == null || qty < 1) {
                        return 'Must be at least 1';
                      }
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _pickImages() async {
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Permission denied: ${e.message ?? "Please enable camera and storage permissions in app settings"}',
            ),
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: 'Settings',
              onPressed: () {
                // You can add app settings navigation here if needed
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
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
    final categoryPrefix =
        _selectedPrimaryCategory?.substring(0, 3).toUpperCase() ?? 'PRD';
    final namePrefix =
        _nameController.text.trim().isNotEmpty
            ? _nameController.text.trim().substring(0, 3).toUpperCase()
            : 'ITM';
    return '$categoryPrefix-$namePrefix-$timestamp';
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

    if (_selectedPrimaryCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a primary category')),
      );
      return;
    }

    // Secondary category is optional - removed validation

    if (_selectedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one product image')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });
    try {
      final productAttributes = ref.read(productAttributesProvider);

      // Generate unique SKU if not provided
      final sku =
          _skuController.text.trim().isNotEmpty
              ? _skuController.text.trim()
              : _generateUniqueSKU();

      // Generate unique slug for SEO
      final slug = _generateSlug();

      // Process and upload images first
      List<String> imageUrls = [];
      if (_selectedImages.isNotEmpty) {
        try {
          for (int i = 0; i < _selectedImages.length; i++) {
            final XFile imageFile = _selectedImages[i];

            // Create multipart request for image upload using the web-compatible method
            final managementService = ref.read(
              productManagementServiceProvider,
            );

            // Upload the image directly from XFile (web-compatible)
            final imageUrl = await managementService
                .uploadProductImageFromXFile(imageFile);
            imageUrls.add(imageUrl);

            // Log successful image upload (removed print for production)
          }
        } catch (imageError) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error uploading images: $imageError'),
                backgroundColor: Colors.red,
              ),
            );
          }
          setState(() {
            _isLoading = false;
          });
          return;
        }
      }

      final productData = {
        'name': _nameController.text.trim(),
        'description': _descriptionController.text.trim(),
        'price': double.parse(_priceController.text),
        'brand':
            _styleController.text.trim(), // Use style field as brand for now
        'primaryCategory': _selectedPrimaryCategory!,
        'secondaryCategory':
            _selectedSecondaryCategory ?? _selectedPrimaryCategory!,
        // Multi-category support
        'secondaryCategories': _selectedSecondaryCategories,
        'sellerVisibilityCategories': _selectedVisibilityCategories,
        'crossCategoryTags': _selectedCrossCategoryTags,
        'featured': _isFeatured,
        // Existing fields
        'color': productAttributes.selectedColorIds,
        'size': productAttributes.selectedSizeIds,
        'material':
            productAttributes.selectedMaterialIds.isNotEmpty
                ? productAttributes.selectedMaterialIds.first
                : '', // Take first material or empty string
        'countInStock': int.parse(_countInStockController.text),
        'style': _styleController.text.trim(),
        'tags': _selectedTags,
        'occasion':
            _selectedOccasions.isNotEmpty
                ? _selectedOccasions.first
                : '', // Take first occasion or empty string
        'discount':
            _discountController.text.isNotEmpty
                ? double.parse(_discountController.text)
                : null,
        'sku': sku,
        'slug': slug, // Add unique slug
        'metaDescription': _metaDescriptionController.text.trim(),
        'keywords': _selectedKeywords,
        'images': imageUrls, // Now contains actual uploaded image URLs
        'specifications': _specifications,
        'isNew': true,
        'status': 'pending', // Products start as pending approval
      };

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
    _countInStockController.clear();
    _discountController.clear();
    _skuController.clear();
    _metaDescriptionController.clear();

    setState(() {
      _selectedPrimaryCategory = null;
      _selectedSecondaryCategory = null;
      _primaryCategories = [];
      _secondaryCategories = [];
      _isLoadingCategories = false;
      _selectedTags.clear();
      _selectedOccasions.clear();
      _selectedKeywords.clear();
      _specifications.clear();
      _selectedImages.clear();
    });

    // Clear attribute selections
    ref.read(productAttributesProvider.notifier).clearSelections();
  }

  /// Load attributes when category changes  /// Generate product variants from selected attributes
  Future<void> _generateVariants() async {
    final productAttributes = ref.read(productAttributesProvider);

    if (productAttributes.selectedColorIds.isEmpty ||
        productAttributes.selectedSizeIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select colors and sizes to generate variants'),
        ),
      );
      return;
    }

    setState(() => _isGeneratingVariants = true);

    try {
      // Use the provider to generate variants
      final variants =
          ref.read(productAttributesProvider.notifier).generateVariants();

      setState(() {
        _isGeneratingVariants = false;
      });

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Generated ${variants.length} variants')),
      );
    } catch (e) {
      setState(() => _isGeneratingVariants = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to generate variants: $e')),
        );
      }
    }
  }

  // Helper method for multi-category selection
  Widget _buildMultiCategorySelector(
    String title,
    List<CatalogItem> availableCategories,
    List<String> selectedCategories,
    Function(List<String>) onChanged,
    String helperText,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        Text(
          helperText,
          style: const TextStyle(fontSize: 14, color: Colors.black54),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children:
              availableCategories.map((category) {
                final isSelected = selectedCategories.contains(category.id);
                return FilterChip(
                  label: Text(category.name),
                  selected: isSelected,
                  onSelected: (selected) {
                    final updatedCategories = List<String>.from(
                      selectedCategories,
                    );
                    if (selected) {
                      updatedCategories.add(category.id);
                    } else {
                      updatedCategories.remove(category.id);
                    }
                    onChanged(updatedCategories);
                  },
                  selectedColor: Colors.black.withOpacity(0.1),
                  checkmarkColor: Colors.black,
                );
              }).toList(),
        ),
        if (selectedCategories.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            '${selectedCategories.length} categories selected',
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ],
    );
  }

  // Helper method for cross-category tags
  Widget _buildCrossCategoryTagsField() {
    final TextEditingController tagsController = TextEditingController();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Cross-Category Discovery Tags',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        const Text(
          'Tags to help customers find this product across different categories',
          style: TextStyle(fontSize: 14, color: Colors.black54),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: tagsController,
                decoration: const InputDecoration(
                  labelText: 'Add tag',
                  border: OutlineInputBorder(),
                  hintText: 'e.g., trending, bestseller, seasonal',
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: () {
                final tag = tagsController.text.trim();
                if (tag.isNotEmpty &&
                    !_selectedCrossCategoryTags.contains(tag)) {
                  setState(() {
                    _selectedCrossCategoryTags.add(tag);
                    tagsController.clear();
                  });
                }
              },
              child: const Text('Add'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_selectedCrossCategoryTags.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children:
                _selectedCrossCategoryTags.map((tag) {
                  return Chip(
                    label: Text(tag),
                    deleteIcon: const Icon(Icons.close, size: 16),
                    onDeleted: () {
                      setState(() {
                        _selectedCrossCategoryTags.remove(tag);
                      });
                    },
                  );
                }).toList(),
          ),
        ] else ...[
          const Text(
            'No tags added yet',
            style: TextStyle(fontSize: 14, color: Colors.black54),
          ),
        ],
      ],
    );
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
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saveAsDraft,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('Save as Draft'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _isProductValid() ? _submitProduct : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child:
                        _isLoading
                            ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                            : const Text(
                              'Publish Product',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildValidationSummary() {
    final validationItems = _getValidationItems();
    final completedItems =
        validationItems.where((item) => item['isValid']).length;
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
          ...validationItems
              .map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Icon(
                        item['isValid']
                            ? Icons.check_circle
                            : Icons.error_outline,
                        size: 20,
                        color: item['isValid'] ? Colors.green : Colors.red,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item['title'],
                          style: TextStyle(
                            color:
                                item['isValid']
                                    ? Colors.green.shade700
                                    : Colors.red.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
        ],
      ),
    );
  }

  Widget _buildProductPreviewCard() {
    final productAttributes = ref.watch(productAttributesProvider);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Product Image Preview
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
                _selectedImages.isNotEmpty
                    ? ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        topRight: Radius.circular(12),
                      ),
                      child: FutureBuilder<Uint8List>(
                        future: _selectedImages.first.readAsBytes(),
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
                            'No image selected',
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
                    if (_originalPriceController.text.isNotEmpty &&
                        _originalPriceController.text !=
                            _priceController.text) ...[
                      const SizedBox(width: 8),
                      Text(
                        '\$${_originalPriceController.text}',
                        style: TextStyle(
                          fontSize: 16,
                          decoration: TextDecoration.lineThrough,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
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
                    if (_countInStockController.text.isNotEmpty)
                      _buildDetailChip(
                        'Stock: ${_countInStockController.text}',
                      ),
                    if (productAttributes.selectedColorIds.isNotEmpty)
                      _buildDetailChip(
                        '${productAttributes.selectedColorIds.length} Colors',
                      ),
                    if (_weightController.text.isNotEmpty)
                      _buildDetailChip('Weight: ${_weightController.text}'),
                  ],
                ),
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
        'title': 'At least one product image',
        'isValid': _selectedImages.isNotEmpty,
      },
      {
        'title': 'Product category',
        'isValid': _selectedPrimaryCategory != null,
      },
      {
        'title': 'Stock quantity',
        'isValid': _countInStockController.text.isNotEmpty,
      },
      {
        'title': 'SKU (Stock Keeping Unit)',
        'isValid': _skuController.text.isNotEmpty,
      },
      {
        'title': 'Product specifications',
        'isValid':
            _brandController.text.isNotEmpty ||
            _materialController.text.isNotEmpty,
      },
      {
        'title': 'Shipping information',
        'isValid':
            _shippingClassController.text.isNotEmpty ||
            _requiresShipping == false,
      },
    ];
  }

  bool _isProductValid() {
    final validationItems = _getValidationItems();
    final requiredItems = validationItems.take(6); // First 6 are required
    return requiredItems.every((item) => item['isValid']);
  }

  Future<void> _saveAsDraft() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Simulate saving draft
      await Future.delayed(const Duration(milliseconds: 800));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Product saved as draft successfully!'),
            backgroundColor: Colors.green,
          ),
        );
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
}
