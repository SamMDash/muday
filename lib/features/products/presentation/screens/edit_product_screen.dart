import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/products/presentation/providers/product_management_provider.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:logger/logger.dart';

final logger = Logger();

class EditProductScreen extends ConsumerStatefulWidget {
  final String productId;

  const EditProductScreen({
    super.key,
    required this.productId,
  });

  @override
  ConsumerState<EditProductScreen> createState() => _EditProductScreenState();
}

class _EditProductScreenState extends ConsumerState<EditProductScreen> {
  final _formKey = GlobalKey<FormState>();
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
  List<String> _specifications = [];
  List<String> _currentImages = [];
  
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
  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadProduct();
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
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await _productService.getCategories();
      setState(() {
        _categories = categories;
      });
    } catch (e) {
      logger.e('Error loading categories: $e');
    }
  }

  Future<void> _loadProduct() async {
    try {
      final product = await _productService.fetchProductById(widget.productId);
      
      _nameController.text = product.name;
      _descriptionController.text = product.description;
      _priceController.text = product.price.toString();
      _stockController.text = product.countInStock.toString();
      _brandController.text = product.brand;
      _materialController.text = product.material;
      _discountController.text = product.discount?.toString() ?? '';
      
      setState(() {
        _selectedCategory = product.category;
        _selectedColors = product.colors;
        _selectedSizes = product.sizes;
        _specifications = product.specifications;
        _currentImages = product.images;
        _isFeatured = product.isFeatured;
        _isNew = product.isNew;
        _isLoading = false;
      });
    } catch (e) {
      logger.e('Error loading product: $e');
      setState(() {
        _loadError = e.toString();
        _isLoading = false;
      });
    }
  }

  void _addColor(String color) {
    if (!_selectedColors.contains(color)) {
      setState(() {
        _selectedColors.add(color);
      });
    }
  }

  void _removeColor(String color) {
    setState(() {
      _selectedColors.remove(color);
    });
  }

  void _addSize(String size) {
    if (!_selectedSizes.contains(size)) {
      setState(() {
        _selectedSizes.add(size);
      });
    }
  }

  void _removeSize(String size) {
    setState(() {
      _selectedSizes.remove(size);
    });
  }

  void _addSpecification(String spec) {
    if (spec.isNotEmpty && !_specifications.contains(spec)) {
      setState(() {
        _specifications.add(spec);
      });
    }
  }

  void _removeSpecification(int index) {
    setState(() {
      _specifications.removeAt(index);
    });
  }

  void _removeImage(int index) {
    setState(() {
      _currentImages.removeAt(index);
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

    if (_currentImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please include at least one image')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final notifier = ref.read(productManagementProvider.notifier);
      
      // Create product data
      final productData = {
        'name': _nameController.text,
        'description': _descriptionController.text,
        'price': double.parse(_priceController.text),
        'category': _selectedCategory,
        'color': _selectedColors,
        'size': _selectedSizes,
        'brand': _brandController.text,
        'images': _currentImages,
        'thumbnailUrl': _currentImages.first, // Use first image as thumbnail
        'countInStock': int.parse(_stockController.text),
        'material': _materialController.text,
        'discount': _discountController.text.isNotEmpty 
            ? double.parse(_discountController.text) 
            : 0,
        'featured': _isFeatured,
        'isNew': _isNew,
        'specifications': _specifications,
      };
      
      // Update the product
      final result = await notifier.updateProduct(widget.productId, productData);
      
      if (result != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Product updated successfully')),
        );
        context.pop(); // Go back to previous screen
      }
    } catch (e) {
      logger.e('Error updating product: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating product: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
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
        title: const Text('Edit Product'),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_loadError != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text('Error: $_loadError', style: TextStyle(color: Colors.red)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadProduct,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    return _isSubmitting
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
                  
                  // Colors Management
                  _buildColorsEditor(),
                  const SizedBox(height: 16),
                  
                  // Sizes Management
                  _buildSizesEditor(),
                  const SizedBox(height: 24),
                  
                  // Specifications Section
                  _buildSpecificationsEditor(),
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
                  _buildImagesEditor(),
                  const SizedBox(height: 32),
                  
                  // Submit Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _submitForm,
                      child: const Text('UPDATE PRODUCT'),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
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

  Widget _buildColorsEditor() {
    final TextEditingController _ = TextEditingController();
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Colors', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  hintText: 'Select a color',
                ),
                items: _availableColors
                    .where((c) => !_selectedColors.contains(c))
                    .map((color) {
                  return DropdownMenuItem<String>(
                    value: color,
                    child: Text(color),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    _addColor(value);
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _selectedColors.map((color) {
            return Chip(
              label: Text(color),
              deleteIcon: const Icon(Icons.close, size: 16),
              onDeleted: () => _removeColor(color),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildSizesEditor() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Sizes', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  hintText: 'Select a size',
                ),
                items: _availableSizes
                    .where((s) => !_selectedSizes.contains(s))
                    .map((size) {
                  return DropdownMenuItem<String>(
                    value: size,
                    child: Text(size),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    _addSize(value);
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _selectedSizes.map((size) {
            return Chip(
              label: Text(size),
              deleteIcon: const Icon(Icons.close, size: 16),
              onDeleted: () => _removeSize(size),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildSpecificationsEditor() {
    final TextEditingController specController = TextEditingController();
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Specifications'),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: specController,
                decoration: const InputDecoration(
                  labelText: 'Specification',
                  hintText: 'Enter product specification',
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: () {
                _addSpecification(specController.text.trim());
                specController.clear();
              },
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
      ],
    );
  }

  Widget _buildImagesEditor() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Current Images:', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (_currentImages.isEmpty)
          const Text('No images available. Please upload at least one image.'),
        if (_currentImages.isNotEmpty)
          SizedBox(
            height: 120,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _currentImages.length,
              itemBuilder: (context, index) {
                final imageUrl = _currentImages[index];
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          imageUrl,
                          width: 100,
                          height: 100,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              width: 100,
                              height: 100,
                              color: Colors.grey[200],
                              child: const Icon(Icons.broken_image),
                            );
                          },
                        ),
                      ),
                      if (_currentImages.length > 1) // Don't allow deleting if only one image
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
    );
  }
}
