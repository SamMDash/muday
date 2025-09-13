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
import '../widgets/addproducts/advanced_material_selector.dart';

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
  // Category selection
  // Simplified 2-level category selection
  String? _selectedPrimaryCategory;
  String? _selectedSecondaryCategory;
  
  // Category data
  List<CatalogItem> _primaryCategories = [];
  List<CatalogItem> _secondaryCategories = [];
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
      final categories = await NavigationService.getSecondaryCategories(primaryCategory);
      setState(() {
        _secondaryCategories = categories;
        _isLoadingCategories = false;
      });
    } catch (e) {
      setState(() => _isLoadingCategories = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _loadPrimaryCategories();
    // Load default category attributes (if any default category is available)
    // This will ensure colors are available when the widget first loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Load attributes for 'all' category by default to show standard colors
      ref
          .read(categoryAttributesProvider.notifier)
          .loadCategoryAttributes('all');
    });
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
            title: Row(
              children: [
                const Icon(Icons.add_box_rounded, color: Colors.white),
                const SizedBox(width: 8),
                const Text(
                  'Add Product',
                  style: TextStyle(color: Colors.white),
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
                _buildCategorySection(),
                const SizedBox(height: 24),
                _buildAttributesSection(),
                const SizedBox(height: 24),
                _buildImageSection(),
                const SizedBox(height: 24),
                _buildAdvancedSection(),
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
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Product name is required';
                      }
                      if (value.trim().length < 3) {
                        return 'Product name must be at least 3 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Description *',
                      hintText: 'Enter product description',
                      prefixIcon: Icon(Icons.description_outlined),
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                      ),
                    ),
                    maxLines: 4,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Description is required';
                      }
                      if (value.trim().length < 10) {
                        return 'Description must be at least 10 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _priceController,
                          decoration: const InputDecoration(
                            labelText: 'Price *',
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
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _styleController,
                    decoration: const InputDecoration(
                      labelText: 'Style',
                      hintText: 'e.g., Casual, Formal',
                      prefixIcon: Icon(Icons.style_outlined),
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildEnhancedMaterialSelector(),
                ],
              ),
            ),
          ),
        );
      },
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
                        'Category & Classification',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  // Simplified 2-level category selection
                  Card(
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Primary Category Dropdown
                          DropdownButtonFormField<String>(
                            decoration: const InputDecoration(
                              labelText: 'Primary Category',
                              border: OutlineInputBorder(),
                            ),
                            initialValue: _selectedPrimaryCategory,
                            hint: const Text('Select Primary Category'),
                            items: _primaryCategories.map((category) {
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
                            ),
                            initialValue: _selectedSecondaryCategory,
                            hint: const Text('Select Secondary Category'),
                            items: _secondaryCategories.map((category) {
                              return DropdownMenuItem<String>(
                                value: category.id,
                                child: Text(category.name),
                              );
                            }).toList(),
                            onChanged: _selectedPrimaryCategory != null ? (value) {
                              setState(() {
                                _selectedSecondaryCategory = value;
                              });
                            } : null,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please select a secondary category';
                              }
                              return null;
                            },
                          ),
                          
                          if (_isLoadingCategories) ...[
                            const SizedBox(height: 16),
                            const Center(
                              child: CircularProgressIndicator(),
                            ),
                          ],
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
                            Icons.image_outlined,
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
                      TextButton.icon(
                        onPressed: _pickImages,
                        icon: const Icon(Icons.add_a_photo),
                        label: const Text('Add Images'),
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
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (_selectedImages.isEmpty)
                    Container(
                      width: double.infinity,
                      height: 120,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[400]!),
                        borderRadius: BorderRadius.circular(12),
                        color: Colors.grey[100],
                      ),
                      child: const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.image, size: 48, color: Colors.grey),
                            SizedBox(height: 8),
                            Text('No images selected'),
                          ],
                        ),
                      ),
                    )
                  else
                    SizedBox(
                      height: 120,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _selectedImages.length,
                        itemBuilder: (context, index) {
                          return Container(
                            width: 120,
                            margin: const EdgeInsets.only(right: 8),
                            child: Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: FutureBuilder<Uint8List>(
                                    future:
                                        _selectedImages[index].readAsBytes(),
                                    builder: (context, snapshot) {
                                      if (snapshot.hasData) {
                                        return Image.memory(
                                          snapshot.data!,
                                          width: 120,
                                          height: 120,
                                          fit: BoxFit.cover,
                                        );
                                      } else {
                                        return Container(
                                          width: 120,
                                          height: 120,
                                          color: Colors.grey[300],
                                          child: const Center(
                                            child: CircularProgressIndicator(),
                                          ),
                                        );
                                      }
                                    },
                                  ),
                                ),
                                Positioned(
                                  top: 4,
                                  right: 4,
                                  child: GestureDetector(
                                    onTap: () => _removeImage(index),
                                    child: Container(
                                      decoration: const BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.close,
                                        color: Colors.white,
                                        size: 20,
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
              ),
            ),
          ),
        );
      },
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
    final productAttributes = ref.watch(productAttributesProvider);
    final category = _selectedPrimaryCategory ?? 'all';

    return AdvancedMaterialSelector(
      category: category,
      selectedMaterialIds: productAttributes.selectedMaterialIds,
      onSelectionChanged: (List<String> materialIds) {
        // Update the selected materials in the provider
        ref
            .read(productAttributesProvider.notifier)
            .updateSelectedMaterials(materialIds);
      },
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

    if (_selectedSecondaryCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a secondary category')),
      );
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

      final productData = {
        'name': _nameController.text.trim(),
        'description': _descriptionController.text.trim(),
        'price': double.parse(_priceController.text),
        'brand': _styleController.text.trim(), // Use style field as brand for now
        'primaryCategory': _selectedPrimaryCategory!,
        'secondaryCategory': _selectedSecondaryCategory ?? _selectedPrimaryCategory!,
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
}
