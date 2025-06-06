import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/products/presentation/providers/product_management_provider.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/products/data/models/product_options.dart';
import 'package:zemen/shared/widgets/multi_select_widget.dart';
import 'package:logger/logger.dart';

final logger = Logger();

class AddProductScreen extends ConsumerStatefulWidget {
  const AddProductScreen({super.key});

  @override
  ConsumerState<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends ConsumerState<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();
  final ProductService _productService = ProductService();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();
  final _materialController = TextEditingController();
  final _discountController = TextEditingController();
  final _styleController = TextEditingController();
  final _skuController = TextEditingController();
  final _metaDescriptionController = TextEditingController();
  
  String _selectedCategory = '';
  String _selectedBrand = '';
  String _selectedMainCategory = '';
  String _selectedSubCategory = '';
  String _selectedSection = '';
  String _selectedStyle = '';
  List<String> _selectedColors = [];
  List<String> _selectedSizes = [];
  List<String> _selectedOccasions = [];  List<String> _selectedTags = [];
  final List<String> _selectedKeywords = [];
  final List<String> _specifications = [];
  final _specificationController = TextEditingController();
  final _tagController = TextEditingController();
  final _keywordController = TextEditingController();
  
  // Dynamic options loaded from backend
  ProductOptions? _productOptions;
  bool _isLoadingOptions = true;
  String? _optionsError;
  
  bool _isFeatured = false;
  bool _isNew = true;
  bool _isLoading = false;
  final List<File> _selectedImages = [];
    @override
  void initState() {
    super.initState();
    _loadProductOptions();
  }
  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _materialController.dispose();
    _discountController.dispose();
    _specificationController.dispose();
    _styleController.dispose();
    _skuController.dispose();
    _metaDescriptionController.dispose();
    _tagController.dispose();
    _keywordController.dispose();
    super.dispose();
  }
  Future<void> _loadProductOptions() async {
    try {
      setState(() {
        _isLoadingOptions = true;
        _optionsError = null;
      });
      
      final options = await _productService.getProductOptions();
      if (!mounted) return;
      
      setState(() {
        _productOptions = ProductOptions.fromJson(options);
        _isLoadingOptions = false;
      });
    } catch (e) {
      logger.e('Error loading product options: $e');
      if (!mounted) return;
      setState(() {
        _optionsError = e.toString();
        _isLoadingOptions = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading product options: $e')),
      );
    }
  }

  Future<void> _pickImages() async {
    try {
      final List<XFile> pickedFiles = await _picker.pickMultiImage();

      if (pickedFiles.isNotEmpty) {
        if (!mounted) return;
        setState(() {
          _selectedImages.addAll(pickedFiles.map((xFile) => File(xFile.path)).toList());
        });
      }
    } catch (e) {
      logger.e('Error picking images: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking images: $e')),
      );
    }
  }

  void _removeImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
    });
  }

  void _addSpecification() {
    final spec = _specificationController.text.trim();
    if (spec.isNotEmpty) {
      setState(() {
        _specifications.add(spec);
        _specificationController.clear();
      });
    }
  }

  void _removeSpecification(int index) {
    setState(() {
      _specifications.removeAt(index);
    });
  }
  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }    if (_selectedMainCategory.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a main category')),
      );
      return;
    }

    if (_selectedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please upload at least one image')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final notifier = ref.read(productManagementProvider.notifier);
      List<String> imageUrls = [];
      
      // Upload images
      for (var image in _selectedImages) {
        final url = await notifier.uploadProductImage(image);
        if (url != null) {
          imageUrls.add(url);
        }
      }
      
      if (imageUrls.isEmpty) {
        throw Exception('Failed to upload images');
      }
        // Create product data
      final authState = ref.read(authServiceProvider);
      final user = authState.user;
        if (user == null || !(user.isSeller || user.isAdmin)) {
        throw Exception('Only sellers and admins can add products');
      }
        final productData = {
        'name': _nameController.text,
        'description': _descriptionController.text,
        'price': double.parse(_priceController.text),
        'category': _selectedCategory,
        'brand': _selectedBrand,
        'mainCategory': _selectedMainCategory,
        'subCategory': _selectedSubCategory,
        'section': _selectedSection,
        'color': _selectedColors,
        'size': _selectedSizes,
        'style': _selectedStyle,
        'occasion': _selectedOccasions,
        'tags': _selectedTags,
        'images': imageUrls,
        'thumbnailUrl': imageUrls.first, // Use first image as thumbnail
        'countInStock': int.parse(_stockController.text),
        'material': _materialController.text,
        'discount': _discountController.text.isNotEmpty 
            ? double.parse(_discountController.text) 
            : 0,
        'featured': _isFeatured,
        'isNew': _isNew,
        'specifications': _specifications,
        'seller': user.id, // Set the seller ID
        'status': 'pending', // All new products start as pending
        'sku': _skuController.text.isNotEmpty ? _skuController.text : null,
        'metaDescription': _metaDescriptionController.text.isNotEmpty ? _metaDescriptionController.text : null,
        'keywords': _selectedKeywords,
      };
      
      // Add the product
      final result = await notifier.addProduct(productData);
        if (result != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Product submitted for review. You will be notified once it\'s approved.'),
            duration: Duration(seconds: 4),
          ),
        );
        context.pop(); // Go back to previous screen
      }
    } catch (e) {
      logger.e('Error adding product: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error adding product: $e')),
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

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authServiceProvider);
    final user = authState.user;      // Check if user is a seller or admin - both can add products
    if (user == null || !(user.isSeller || user.isAdmin)) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Add Product'),
        ),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.business_center, size: 64, color: Colors.grey),
              SizedBox(height: 16),              Text(
                'Only sellers and admins can add products',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text(
                'Contact support to become a seller or admin',
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Product'),
      ),      body: _isLoadingOptions
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Loading product options...'),
                ],
              ),
            )
          : _optionsError != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error, size: 64, color: Colors.red),
                      const SizedBox(height: 16),
                      const Text(
                        'Failed to load product options',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _optionsError!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadProductOptions,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Basic Information Section
                    _buildSectionTitle('Basic Information'),
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Product Name *',
                        hintText: 'Enter product name',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter product name';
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
                        alignLabelWithHint: true,
                      ),
                      minLines: 3,
                      maxLines: 5,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter product description';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    // Pricing & Inventory Section
                    _buildSectionTitle('Pricing & Inventory'),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _priceController,
                            decoration: const InputDecoration(
                              labelText: 'Price *',
                              hintText: 'Enter price',
                              prefixText: '\$',
                            ),
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                  RegExp(r'^\d+\.?\d{0,2}')),
                            ],
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter price';
                              }
                              if (double.tryParse(value) == null) {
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
                              labelText: 'Discount',
                              hintText: 'Enter discount',
                              suffixText: '%',
                            ),
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(RegExp(r'^\d{0,2}$')),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _stockController,
                      decoration: const InputDecoration(
                        labelText: 'Stock Quantity *',
                        hintText: 'Enter stock quantity',
                      ),
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter stock quantity';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                      // Category & Attributes Section
                    _buildSectionTitle('Category & Attributes'),
                    
                    // Main Category Selection
                    DropdownButtonFormField<String>(
                      value: (_productOptions?.mainCategories.isEmpty ?? true) ? null : _selectedMainCategory.isNotEmpty ? _selectedMainCategory : null,
                      decoration: const InputDecoration(
                        labelText: 'Main Category *',
                        hintText: 'Select main category',
                      ),
                      items: (_productOptions?.mainCategories.isEmpty ?? true)
                          ? [
                              const DropdownMenuItem<String>(
                                value: 'loading',
                                child: Text('Loading categories...'),
                              ),
                            ]                          : _productOptions!.mainCategories.map((category) {
                              return DropdownMenuItem<String>(
                                value: category,
                                child: Text(category),
                              );
                            }).toList(),
                      onChanged: (value) {
                        if (value != null && value != 'loading') {
                          setState(() {
                            _selectedMainCategory = value;
                            _selectedSubCategory = ''; // Reset subcategory
                            _selectedSection = ''; // Reset section
                          });
                        }
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty || value == 'loading') {
                          return 'Please select a main category';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    // Subcategory Selection
                    DropdownButtonFormField<String>(
                      value: _selectedSubCategory.isNotEmpty ? _selectedSubCategory : null,
                      decoration: const InputDecoration(
                        labelText: 'Subcategory',
                        hintText: 'Select subcategory',
                      ),
                      items: _selectedMainCategory.isEmpty || _productOptions == null
                          ? [
                              const DropdownMenuItem<String>(
                                value: '',
                                child: Text('Select main category first'),
                              ),
                            ]
                          : [
                              const DropdownMenuItem<String>(
                                value: '',
                                child: Text('Select a subcategory'),
                              ),
                              ..._productOptions!.getSubCategoriesFor(_selectedMainCategory).map((subCategory) {
                                return DropdownMenuItem<String>(
                                  value: subCategory,
                                  child: Text(subCategory),
                                );
                              }).toList(),
                            ],
                      onChanged: (value) {
                        setState(() {
                          _selectedSubCategory = value ?? '';
                          _selectedSection = ''; // Reset section
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    // Section Selection
                    DropdownButtonFormField<String>(
                      value: _selectedSection.isNotEmpty ? _selectedSection : null,
                      decoration: const InputDecoration(
                        labelText: 'Section',
                        hintText: 'Select section',
                      ),
                      items: _selectedMainCategory.isEmpty || _selectedSubCategory.isEmpty || _productOptions == null
                          ? [
                              const DropdownMenuItem<String>(
                                value: '',
                                child: Text('Select subcategory first'),
                              ),
                            ]
                          : [
                              const DropdownMenuItem<String>(
                                value: '',
                                child: Text('Select a section'),
                              ),
                              ..._productOptions!.getSectionsFor(_selectedMainCategory, _selectedSubCategory).map((section) {
                                return DropdownMenuItem<String>(
                                  value: section,
                                  child: Text(section),
                                );
                              }).toList(),
                            ],
                      onChanged: (value) {
                        setState(() {
                          _selectedSection = value ?? '';
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    // Legacy Category (for backward compatibility)
                    DropdownButtonFormField<String>(
                      value: (_productOptions?.categories.isEmpty ?? true) ? null : _selectedCategory.isNotEmpty ? _selectedCategory : null,
                      decoration: const InputDecoration(
                        labelText: 'Legacy Category',
                        hintText: 'Select legacy category (optional)',
                      ),
                      items: (_productOptions?.categories.isEmpty ?? true)
                          ? [
                              const DropdownMenuItem<String>(
                                value: '',
                                child: Text('No legacy categories available'),
                              ),
                            ]
                          : [
                              const DropdownMenuItem<String>(
                                value: '',
                                child: Text('Select a legacy category'),
                              ),
                              ..._productOptions!.categories.map((category) {
                                return DropdownMenuItem<String>(
                                  value: category,
                                  child: Text(category),
                                );
                              }).toList(),
                            ],
                      onChanged: (value) {
                        setState(() {
                          _selectedCategory = value ?? '';
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: (_productOptions?.brands.isEmpty ?? true) ? null : _selectedBrand.isNotEmpty ? _selectedBrand : null,
                      decoration: const InputDecoration(
                        labelText: 'Brand',
                        hintText: 'Select brand',
                      ),
                      items: (_productOptions?.brands.isEmpty ?? true)
                          ? [
                              const DropdownMenuItem<String>(
                                value: '',
                                child: Text('No brands available'),
                              ),
                            ]
                          : [
                              const DropdownMenuItem<String>(
                                value: '',
                                child: Text('Select a brand'),
                              ),
                              ..._productOptions!.brands.map((brand) {
                                return DropdownMenuItem<String>(
                                  value: brand,
                                  child: Text(brand),
                                );
                              }).toList(),
                            ],
                      onChanged: (value) {
                        setState(() {
                          _selectedBrand = value ?? '';
                        });
                      },
                    ),
                    const SizedBox(height: 16),                    DropdownButtonFormField<String>(
                      value: (_productOptions?.materials.isEmpty ?? true) ? null : _materialController.text.isNotEmpty ? _materialController.text : null,
                      decoration: const InputDecoration(
                        labelText: 'Material',
                        hintText: 'Select material',
                      ),
                      items: (_productOptions?.materials.isEmpty ?? true)
                          ? [
                              const DropdownMenuItem<String>(
                                value: '',
                                child: Text('No materials available'),
                              ),
                            ]
                          : [
                              const DropdownMenuItem<String>(
                                value: '',
                                child: Text('Select a material'),
                              ),
                              ..._productOptions!.materials.map((material) {
                                return DropdownMenuItem<String>(
                                  value: material,
                                  child: Text(material),
                                );
                              }).toList(),
                            ],
                      onChanged: (value) {                        setState(() {
                          _materialController.text = value ?? '';
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    // Style Selection
                    DropdownButtonFormField<String>(
                      value: (_productOptions?.styles.isEmpty ?? true) ? null : _selectedStyle.isNotEmpty ? _selectedStyle : null,
                      decoration: const InputDecoration(
                        labelText: 'Style',
                        hintText: 'Select style',
                      ),
                      items: (_productOptions?.styles.isEmpty ?? true)
                          ? [
                              const DropdownMenuItem<String>(
                                value: '',
                                child: Text('No styles available'),
                              ),
                            ]
                          : [
                              const DropdownMenuItem<String>(
                                value: '',
                                child: Text('Select a style'),
                              ),
                              ..._productOptions!.styles.map((style) {
                                return DropdownMenuItem<String>(
                                  value: style,
                                  child: Text(style),
                                );
                              }).toList(),
                            ],
                      onChanged: (value) {
                        setState(() {
                          _selectedStyle = value ?? '';
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    // SKU Field
                    TextFormField(
                      controller: _skuController,
                      decoration: const InputDecoration(
                        labelText: 'SKU (Stock Keeping Unit)',
                        hintText: 'Enter product SKU (optional)',
                      ),
                    ),
                    const SizedBox(height: 16),                      // Colors & Sizes
                    if (_productOptions != null && _productOptions!.colors.isNotEmpty)
                      _buildMultiSelect<String>(
                        title: 'Colors',
                        items: _productOptions!.colors.map((color) => MultiSelectItem<String>(color, color)).toList(),
                        selectedValues: _selectedColors,
                        onConfirm: (values) {
                          setState(() {
                            _selectedColors = values;
                          });
                        },
                      ),
                    const SizedBox(height: 16),
                    if (_productOptions != null && _productOptions!.sizes.isNotEmpty)
                      _buildMultiSelect<String>(
                        title: 'Sizes',
                        items: _productOptions!.sizes.map((size) => MultiSelectItem<String>(size, size)).toList(),
                        selectedValues: _selectedSizes,
                        onConfirm: (values) {
                          setState(() {
                            _selectedSizes = values;
                          });
                        },
                      ),
                    const SizedBox(height: 16),
                    
                    // Occasions
                    if (_productOptions != null && _productOptions!.occasions.isNotEmpty)
                      _buildMultiSelect<String>(
                        title: 'Occasions',
                        items: _productOptions!.occasions.map((occasion) => MultiSelectItem<String>(occasion, occasion)).toList(),
                        selectedValues: _selectedOccasions,
                        onConfirm: (values) {
                          setState(() {
                            _selectedOccasions = values;
                          });
                        },
                      ),
                    const SizedBox(height: 16),
                    
                    // Tags
                    if (_productOptions != null && _productOptions!.tags.isNotEmpty)
                      _buildMultiSelect<String>(
                        title: 'Tags',
                        items: _productOptions!.tags.map((tag) => MultiSelectItem<String>(tag, tag)).toList(),
                        selectedValues: _selectedTags,
                        onConfirm: (values) {
                          setState(() {
                            _selectedTags = values;
                          });
                        },
                      ),
                    const SizedBox(height: 16),
                    
                    // Custom Tags Input
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _tagController,
                            decoration: const InputDecoration(
                              labelText: 'Custom Tag',
                              hintText: 'Add custom tag',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.add),
                          onPressed: () {
                            final tag = _tagController.text.trim();
                            if (tag.isNotEmpty && !_selectedTags.contains(tag)) {
                              setState(() {
                                _selectedTags.add(tag);
                                _tagController.clear();
                              });
                            }
                          },
                          tooltip: 'Add Custom Tag',
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    
                    // Keywords Input
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _keywordController,
                            decoration: const InputDecoration(
                              labelText: 'SEO Keyword',
                              hintText: 'Add SEO keyword',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.add),
                          onPressed: () {
                            final keyword = _keywordController.text.trim();
                            if (keyword.isNotEmpty && !_selectedKeywords.contains(keyword)) {
                              setState(() {
                                _selectedKeywords.add(keyword);
                                _keywordController.clear();
                              });
                            }
                          },
                          tooltip: 'Add SEO Keyword',
                        ),
                      ],
                    ),
                    if (_selectedKeywords.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8.0,
                        children: _selectedKeywords.map((keyword) {
                          return Chip(
                            label: Text(keyword),
                            onDeleted: () {
                              setState(() {
                                _selectedKeywords.remove(keyword);
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 16),
                    
                    // Meta Description for SEO
                    TextFormField(
                      controller: _metaDescriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Meta Description (SEO)',
                        hintText: 'Brief description for search engines',
                        alignLabelWithHint: true,
                      ),
                      minLines: 2,
                      maxLines: 3,
                      maxLength: 160,
                    ),
                    const SizedBox(height: 24),
                    
                    // Specifications Section
                    _buildSectionTitle('Specifications'),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _specificationController,
                            decoration: const InputDecoration(
                              labelText: 'Specification',
                              hintText: 'Enter product specification',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.add),
                          onPressed: _addSpecification,
                          tooltip: 'Add Specification',
                        ),
                      ],
                    ),
                    if (_specifications.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Added Specifications:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      ..._specifications.asMap().entries.map((entry) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Row(
                            children: [
                              const Icon(Icons.check, size: 16),
                              const SizedBox(width: 8),
                              Expanded(child: Text(entry.value)),
                              IconButton(
                                icon: const Icon(Icons.delete, size: 16),
                                onPressed: () => _removeSpecification(entry.key),
                                tooltip: 'Remove',
                                color: Colors.red,
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                    const SizedBox(height: 24),
                    
                    // Badges Section
                    _buildSectionTitle('Badges'),
                    CheckboxListTile(
                      title: const Text('Featured Product'),
                      subtitle: const Text('Show in featured products section'),
                      value: _isFeatured,
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _isFeatured = value;
                          });
                        }
                      },
                    ),
                    CheckboxListTile(
                      title: const Text('New Product'),
                      subtitle: const Text('Mark as a new product'),
                      value: _isNew,
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _isNew = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 24),
                    
                    // Images Section
                    _buildSectionTitle('Product Images'),
                    const Text('Upload at least one image of your product'),
                    const SizedBox(height: 16),
                    _buildImagePicker(),
                    const SizedBox(height: 32),
                    
                    // Submit Button
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _submitForm,
                        child: const Text('ADD PRODUCT'),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        const Divider(),
        const SizedBox(height: 16),
      ],
    );
  }
  Widget _buildMultiSelect<T>({
    required String title,
    required List<MultiSelectItem<T>> items,
    required List<T> selectedValues,
    required void Function(List<T>) onConfirm,
  }) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
            child: MultiSelectWidget<T>(
              title: 'Select $title',
              buttonText: 'Select $title',
              items: items,
              selectedValues: selectedValues,
              onChanged: onConfirm,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: _pickImages,
          child: Container(
            width: double.infinity,
            height: 100,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.cloud_upload, size: 32),
                const SizedBox(height: 8),
                const Text('Click to select images'),
                Text(
                  'First image will be used as thumbnail',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_selectedImages.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text(
            'Selected Images:',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 120,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _selectedImages.length,
              itemBuilder: (context, index) {
                final image = _selectedImages[index];
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          image,
                          width: 100,
                          height: 100,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        right: 0,
                        top: 0,
                        child: GestureDetector(
                          onTap: () => _removeImage(index),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.7),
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
                      if (index == 0)
                        Positioned(
                          left: 0,
                          top: 0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primary,
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(8),
                                bottomRight: Radius.circular(8),
                              ),
                            ),
                            child: const Text(
                              'Main',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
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
      ],
    );
  }
}
