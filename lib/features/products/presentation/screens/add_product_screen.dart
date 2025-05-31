import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/products/presentation/providers/product_management_provider.dart';
import 'package:zemen/features/products/services/product_service.dart';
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
  final _brandController = TextEditingController();
  final _materialController = TextEditingController();
  final _discountController = TextEditingController();
  
  String _selectedCategory = '';
  List<String> _selectedColors = [];
  List<String> _selectedSizes = [];
  final List<String> _specifications = [];
  final _specificationController = TextEditingController();
  
  // Available options
  List<String> _categories = [];
  final List<String> _availableColors = [
    'Black', 'White', 'Red', 'Green', 'Blue', 'Yellow', 'Purple', 'Orange', 
    'Pink', 'Gray', 'Brown', 'Navy', 'Teal', 'Maroon', 'Olive'
  ];
  final List<String> _availableSizes = [
    'XS', 'S', 'M', 'L', 'XL', 'XXL', '3XL',
    '36', '38', '40', '42', '44', '46', '48'
  ];
  
  bool _isFeatured = false;
  bool _isNew = true;
  bool _isLoading = false;
  final List<File> _selectedImages = [];
  
  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _brandController.dispose();
    _materialController.dispose();
    _discountController.dispose();
    _specificationController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await _productService.getCategories();
      if (!mounted) return;
      setState(() {
        _categories = categories;
      });
    } catch (e) {
      logger.e('Error loading categories: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading categories: $e')),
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
    }

    if (_selectedCategory.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a category')),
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
      
      if (user == null || !user.isSeller) {
        throw Exception('Only sellers can add products');
      }
      
      final productData = {
        'name': _nameController.text,
        'description': _descriptionController.text,
        'price': double.parse(_priceController.text),
        'category': _selectedCategory,
        'color': _selectedColors,
        'size': _selectedSizes,
        'brand': _brandController.text,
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
    final user = authState.user;
    
    // Check if user is admin or seller
    if (user == null || !(user.isAdmin || user.isSeller)) {
      return const Scaffold(
        body: Center(
          child: Text('You do not have permission to access this page'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Product'),
      ),
      body: _isLoading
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
                    DropdownButtonFormField<String>(
                      value: _categories.isEmpty ? null : _selectedCategory.isNotEmpty ? _selectedCategory : null,
                      decoration: const InputDecoration(
                        labelText: 'Category *',
                        hintText: 'Select product category',
                      ),
                      items: _categories.isEmpty
                          ? [
                              const DropdownMenuItem<String>(
                                value: 'loading',
                                child: Text('Loading categories...'),
                              ),
                            ]
                          : _categories.map((category) {
                              return DropdownMenuItem<String>(
                                value: category,
                                child: Text(category),
                              );
                            }).toList(),
                      onChanged: (value) {
                        if (value != null && value != 'loading') {
                          setState(() {
                            _selectedCategory = value;
                          });
                        }
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty || value == 'loading') {
                          return 'Please select a category';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _brandController,
                      decoration: const InputDecoration(
                        labelText: 'Brand',
                        hintText: 'Enter brand name',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _materialController,
                      decoration: const InputDecoration(
                        labelText: 'Material',
                        hintText: 'Enter material (e.g., Cotton, Leather)',
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Colors & Sizes
                    _buildMultiSelect<String>(
                      title: 'Colors',
                      items: _availableColors.map((color) => MultiSelectItem<String>(color, color)).toList(),
                      selectedValues: _selectedColors,
                      onConfirm: (values) {
                        setState(() {
                          _selectedColors = values;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildMultiSelect<String>(
                      title: 'Sizes',
                      items: _availableSizes.map((size) => MultiSelectItem<String>(size, size)).toList(),
                      selectedValues: _selectedSizes,
                      onConfirm: (values) {
                        setState(() {
                          _selectedSizes = values;
                        });
                      },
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
