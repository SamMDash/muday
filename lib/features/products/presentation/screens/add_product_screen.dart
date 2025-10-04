import 'dart:async';
import 'package:flutter/material.dart';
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
  final _originalPriceController = TextEditingController();
  final _stockController = TextEditingController();
  final _styleController = TextEditingController();
  // _countInStockController removed as part of inventory management cleanup
  final _discountController = TextEditingController();
  final _skuController = TextEditingController();
  final _metaDescriptionController = TextEditingController();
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

  // SEO and Marketing controllers
  final _seoTitleController = TextEditingController();
  final _seoKeywordsController = TextEditingController();
  final _urlSlugController = TextEditingController();
  final _socialMediaTitleController = TextEditingController();
  final _socialMediaDescriptionController = TextEditingController();
  final _promotionalTagsController = TextEditingController();
  final _searchTagsController = TextEditingController();
  final _sectionController = TextEditingController();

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

  // SEO and Marketing properties
  bool _enableRichSnippets = true;
  bool _includeInSitemap = true;
  bool _enableSocialSharing = true;

  // Advanced pricing properties
  String _selectedCurrency = 'ETB';
  String _selectedPricingStrategy = 'fixed';
  bool _enableBulkPricing = false;
  bool _enableWholesalePricing = false;
  // _applyTax removed

  // Non-attribute product properties (managed locally)
  List<String> _selectedTags = [];
  List<String> _selectedOccasions = [];
  final List<String> _selectedKeywords = [];
  final List<String> _specifications = [];
  final List<String> _features = [];
  final List<String> _careInstructions = [];
  final _specController = TextEditingController();
  final _featureController = TextEditingController();
  final _careController = TextEditingController();
  // Specification-related controllers removed
  final List<XFile> _selectedImages =
      []; // Changed from File to XFile for web compatibility

  // UI state
  bool _isGeneratingVariants = false;

  // Product classification toggles
  bool _isNewArrival = true; // default true for convenience
  bool _isBestseller = false;
  bool _isOnSale = false;

  // UI state
  bool _isLoading = false;

  // Progress tracking and auto-save
  // ignore: unused_field
  double _formProgress = 0.0;
  bool _isAutoSaving = false;
  bool _hasUnsavedChanges = false;
  Timer? _autoSaveTimer;
  final List<String> _availableTags = [
    'trending',
    'sale',
    'limited-edition',
    'casual',
    'formal',
  ];

  final List<String> _availableOccasions = [
    'Wedding',
    'Vacation',
    'Formal',
    'Weekend',
    'Holiday',
    'Business',
  ];

  @override
  void initState() {
    super.initState();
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
      _originalPriceController,
      _stockController,
      _skuController,
      _metaDescriptionController,
      _brandController,
      _manufacturerController,
      _modelNumberController,
      _warrantyController,
      _originCountryController,
      // Specification controllers removed
      // Inventory controllers removed
      _seoTitleController,
      _seoKeywordsController,
      _urlSlugController,
      _socialMediaTitleController,
      _socialMediaDescriptionController,
      _promotionalTagsController,
      _searchTagsController,
      _sectionController,
      _specController,
      _featureController,
      _careController,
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

    // Check SEO
    if (_seoTitleController.text.isNotEmpty) completedFields++;
    if (_seoKeywordsController.text.isNotEmpty) completedFields++;
    if (_urlSlugController.text.isNotEmpty) completedFields++;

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
    // _countInStockController removed
    _discountController.dispose();
    _skuController.dispose();
    _metaDescriptionController.dispose();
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

    // SEO and Marketing controllers
    _seoTitleController.dispose();
    _seoKeywordsController.dispose();
    _urlSlugController.dispose();
    _socialMediaTitleController.dispose();
    _socialMediaDescriptionController.dispose();
    _promotionalTagsController.dispose();
    _searchTagsController.dispose();

    // Newly added controllers
    _sectionController.dispose();
    _specController.dispose();
    _featureController.dispose();
    _careController.dispose();
    _originalPriceController.dispose();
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
    return Scaffold(
      // AppBar removed per request — content occupies full screen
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
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildBasicInfoSection(),
                const SizedBox(height: 24),
                const SizedBox(height: 24),
                // Inventory Management removed per request
                _buildSEOMarketingSection(),
                const SizedBox(height: 24),
                const SizedBox(height: 24),
                _buildAttributesSection(),
                const SizedBox(height: 24),
                _buildImageSection(),
                const SizedBox(height: 24),
                _buildVariantsSection(),
                const SizedBox(height: 32),
                _buildProductPreviewSection(),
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

                  // Section (sub-category / section within category)
                  TextFormField(
                    controller: _sectionController,
                    decoration: const InputDecoration(
                      labelText: 'Section',
                      hintText: 'e.g., New In, Shop By Occasion',
                      prefixIcon: Icon(Icons.segment_outlined),
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                      ),
                    ),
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
                              // Original Price field (optional)
                              Expanded(
                                child: TextFormField(
                                  controller: _originalPriceController,
                                  decoration: const InputDecoration(
                                    labelText: 'Original Price',
                                    hintText: '0.00',
                                    prefixIcon: Icon(Icons.receipt_long),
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

                  // Moved Advanced Options (previously in _buildAdvancedSection)
                  // These fields are now part of the Basic Information card.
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
                  const SizedBox(height: 12),
                  // Features and Care Instructions quick entry
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _featureController,
                          decoration: const InputDecoration(
                            labelText: 'Add Feature',
                            hintText: 'Lightweight, Breathable...',
                            prefixIcon: Icon(Icons.star_outline),
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: () {
                          final v = _featureController.text.trim();
                          if (v.isNotEmpty) {
                            setState(() {
                              _features.add(v);
                              _featureController.clear();
                            });
                          }
                        },
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _careController,
                          decoration: const InputDecoration(
                            labelText: 'Add Care Instruction',
                            hintText: 'Hand wash only, Do not bleach...',
                            prefixIcon: Icon(Icons.cleaning_services_outlined),
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: () {
                          final v = _careController.text.trim();
                          if (v.isNotEmpty) {
                            setState(() {
                              _careInstructions.add(v);
                              _careController.clear();
                            });
                          }
                        },
                        icon: const Icon(Icons.add),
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
            ...fields.map(
              (field) => Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: field,
              ),
            ),
          ],
        ),
      ),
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

    return AdvancedColorPicker(
      category: 'all',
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

    return AdvancedSizeSelector(
      category: 'all',
      selectedSizeIds: productAttributes.selectedSizeIds,
      onSelectionChanged: (List<String> sizeIds) {
        // Update the selected sizes in the provider
        ref
            .read(productAttributesProvider.notifier)
            .updateSelectedSizes(sizeIds);
      },
    );
  }

  // _buildEnhancedMaterialSelector removed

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
    // On web this is a no-op
    if (!mounted) return false;

    // Camera permission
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
            final storageStatus = await Permission.storage.status;
            if (!storageStatus.isGranted) {
              final res2 = await Permission.storage.request();
              if (!res2.isGranted) return false;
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

      final productData = {
        'name': _nameController.text.trim(),
        'description': _descriptionController.text.trim(),
        'price': double.parse(_priceController.text),
        'originalPrice':
            _originalPriceController.text.isNotEmpty
                ? double.parse(_originalPriceController.text)
                : null,
        // Normalize brand for server enum/consistency
        'brand':
            _isCustomBrand
                ? _brandController.text.trim().toUpperCase()
                : normalizeBrand(
                  _selectedBrand ?? _brandController.text.trim(),
                ),
        // Provide a fallback category (server requires it)
        'category': fallbackCategory(),
        // Attributes (server expects arrays)
        'colors': productAttributes.selectedColorIds,
        'sizes': productAttributes.selectedSizeIds,
        'material':
            productAttributes.selectedMaterialIds.isNotEmpty
                ? productAttributes.selectedMaterialIds.first
                : '',
        // 'countInStock' (inventory) - include if provided
        'countInStock':
            _stockController.text.isNotEmpty
                ? int.tryParse(_stockController.text) ?? 0
                : 0,
        'style': _styleController.text.trim(),
        'tags': _selectedTags,
        // Server expects occasion as an array
        'occasion': _selectedOccasions,
        'discount':
            _discountController.text.isNotEmpty
                ? double.parse(_discountController.text)
                : null,
        'sku': sku,
        'slug': slug,
        'metaDescription': _metaDescriptionController.text.trim(),
        'keywords': _selectedKeywords,
        'images': imageUrls,
        'thumbnailUrl': imageUrls.isNotEmpty ? imageUrls.first : null,
        'specifications': _specifications,
        'features': _features,
        'careInstructions': _careInstructions,
        'section':
            _sectionController.text.trim().isNotEmpty
                ? _sectionController.text.trim()
                : null,
        // Map UI classification toggles
        'isNewArrival': _isNewArrival,
        'isBestseller': _isBestseller,
        'isOnSale': _isOnSale,
        'status': 'pending',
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
    _metaDescriptionController.clear();
    _brandController.clear();
    _originalPriceController.clear();
    _stockController.clear();
    _sectionController.clear();
    _specController.clear();
    _featureController.clear();
    _careController.clear();

    setState(() {
      _selectedBrand = null;
      _isCustomBrand = false;
      _selectedTags.clear();
      _selectedOccasions.clear();
      _selectedKeywords.clear();
      _specifications.clear();
      _features.clear();
      _careInstructions.clear();
      _isNewArrival = true;
      _isBestseller = false;
      _isOnSale = false;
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
    final productAttributes = ref.watch(productAttributesProvider);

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
                // Selected Colors (swatches) and Sizes (chips) from attribute providers
                if (productAttributes.selectedColorIds.isNotEmpty ||
                    productAttributes.selectedSizeIds.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (productAttributes.selectedColorIds.isNotEmpty)
                        Expanded(
                          child: Consumer(
                            builder: (context, ref, _) {
                              final allColors = ref.watch(
                                categoryColorsProvider,
                              );
                              final selected =
                                  allColors
                                      .where(
                                        (c) => productAttributes
                                            .selectedColorIds
                                            .contains(c.id),
                                      )
                                      .toList();
                              return Wrap(
                                spacing: 8,
                                children:
                                    selected.map((c) {
                                      return Tooltip(
                                        message:
                                            c.displayName.isNotEmpty
                                                ? c.displayName
                                                : (c.hexCode ?? 'Color'),
                                        child: Container(
                                          width: 28,
                                          height: 28,
                                          decoration: BoxDecoration(
                                            color:
                                                c.hexCode != null
                                                    ? Color(
                                                      int.parse(
                                                        '0xFF${c.hexCode!.replaceAll('#', '')}',
                                                      ),
                                                    )
                                                    : Colors.grey,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.grey.shade300,
                                            ),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                              );
                            },
                          ),
                        ),

                      if (productAttributes.selectedSizeIds.isNotEmpty)
                        Expanded(
                          child: Consumer(
                            builder: (context, ref, _) {
                              final allSizes = ref.watch(categorySizesProvider);
                              final selected =
                                  allSizes
                                      .where(
                                        (s) => productAttributes.selectedSizeIds
                                            .contains(s.id),
                                      )
                                      .toList();
                              return Wrap(
                                spacing: 8,
                                children:
                                    selected
                                        .map(
                                          (s) => Chip(
                                            label: Text(
                                              s.displayName.isNotEmpty
                                                  ? s.displayName
                                                  : s.value,
                                            ),
                                          ),
                                        )
                                        .toList(),
                              );
                            },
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
        'title': 'At least one product image',
        'isValid': _selectedImages.isNotEmpty,
      },
      {
        'title': 'Stock quantity',
        // Stock validation removed (inventory handled separately)
        // Provide a default isValid value to avoid null issues in the UI
        'isValid': true,
      },
      {
        'title': 'SKU (Stock Keeping Unit)',
        'isValid': _skuController.text.isNotEmpty,
      },
      {
        'title': 'Product specifications',
        'isValid':
            _brandController.text.isNotEmpty || _specifications.isNotEmpty,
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
