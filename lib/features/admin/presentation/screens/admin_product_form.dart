import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/product_form_data.dart';
import '../../models/admin_dropdown_data.dart';

class AdminProductForm extends ConsumerStatefulWidget {
  final ProductFormData? initialData;
  final VoidCallback? onSaved;

  const AdminProductForm({
    super.key,
    this.initialData,
    this.onSaved,
  });

  @override
  ConsumerState<AdminProductForm> createState() => _AdminProductFormState();
}

class _AdminProductFormState extends ConsumerState<AdminProductForm> {
  final _formKey = GlobalKey<FormState>();
  
  // Controllers
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late TextEditingController _priceController;
  late TextEditingController _stockController;

  // Form state
  String? _selectedBrand;
  String? _selectedCategory;
  String? _selectedSubcategory;
  List<String> _selectedSizes = [];
  List<String> _selectedColors = [];
  List<String> _selectedTags = [];
  List<String> _imageUrls = [];
  bool _isNewIn = false;
  bool _isFeatured = false;
  bool _isBestseller = false;
  bool _isActive = true;

  @override
  void initState() {
    super.initState();
    _initializeControllers();
    _initializeFormData();
  }

  void _initializeControllers() {
    _nameController = TextEditingController(text: widget.initialData?.name ?? '');
    _descriptionController = TextEditingController(text: widget.initialData?.description ?? '');
    _priceController = TextEditingController(text: widget.initialData?.price.toString() ?? '');
    _stockController = TextEditingController(text: widget.initialData?.stock.toString() ?? '');
  }

  void _initializeFormData() {
    if (widget.initialData != null) {
      final data = widget.initialData!;
      _selectedBrand = data.brand.isNotEmpty ? data.brand : null;
      _selectedCategory = data.category.isNotEmpty ? data.category : null;
      _selectedSubcategory = data.subcategory.isNotEmpty ? data.subcategory : null;
      _selectedSizes = List.from(data.sizes);
      _selectedColors = List.from(data.colors);
      _selectedTags = List.from(data.tags);
      _imageUrls = List.from(data.images);
      _isNewIn = data.isNewIn;
      _isFeatured = data.isFeatured;
      _isBestseller = data.isBestseller;
      _isActive = data.isActive;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.initialData != null ? 'Edit Product' : 'Add Product'),
        actions: [
          TextButton(
            onPressed: _saveProduct,
            child: const Text('SAVE'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildBasicInfoSection(),
              const SizedBox(height: 24),
              _buildCategorySection(),
              const SizedBox(height: 24),
              _buildClassificationSection(),
              const SizedBox(height: 24),
              _buildVariantsSection(),
              const SizedBox(height: 24),
              _buildInventorySection(),
              const SizedBox(height: 24),
              _buildImagesSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBasicInfoSection() {
    return _buildSection(
      title: 'Basic Information',
      children: [
        TextFormField(
          controller: _nameController,
          decoration: const InputDecoration(
            labelText: 'Product Name *',
            border: OutlineInputBorder(),
          ),
          validator: (value) => value?.isEmpty == true ? 'Required' : null,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _descriptionController,
          decoration: const InputDecoration(
            labelText: 'Description *',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
          validator: (value) => value?.isEmpty == true ? 'Required' : null,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _priceController,
          decoration: const InputDecoration(
            labelText: 'Price *',
            border: OutlineInputBorder(),
            prefixText: '\$',
          ),
          keyboardType: TextInputType.number,
          validator: (value) {
            if (value?.isEmpty == true) return 'Required';
            if (double.tryParse(value!) == null) return 'Invalid price';
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildCategorySection() {
    return _buildSection(
      title: 'Category & Brand',
      children: [
        // Brand Dropdown
        DropdownButtonFormField<String>(
          value: _selectedBrand,
          decoration: const InputDecoration(
            labelText: 'Brand *',
            border: OutlineInputBorder(),
          ),
          items: AdminDropdownData.brands.map((brand) {
            return DropdownMenuItem(value: brand, child: Text(brand));
          }).toList(),
          onChanged: (value) {
            setState(() {
              _selectedBrand = value;
              _selectedCategory = null; // Reset dependent dropdowns
              _selectedSubcategory = null;
            });
          },
          validator: (value) => value == null ? 'Required' : null,
        ),
        const SizedBox(height: 16),
        
        // Category Dropdown
        DropdownButtonFormField<String>(
          value: _selectedCategory,
          decoration: const InputDecoration(
            labelText: 'Category *',
            border: OutlineInputBorder(),
          ),
          items: _selectedBrand != null 
            ? AdminDropdownData.getCategoriesForBrand(_selectedBrand!).map((category) {
                return DropdownMenuItem(value: category, child: Text(category));
              }).toList()
            : [],
          onChanged: _selectedBrand != null ? (value) {
            setState(() {
              _selectedCategory = value;
              _selectedSubcategory = null; // Reset dependent dropdown
            });
          } : null,
          validator: (value) => value == null ? 'Required' : null,
        ),
        const SizedBox(height: 16),
        
        // Subcategory Dropdown
        DropdownButtonFormField<String>(
          value: _selectedSubcategory,
          decoration: const InputDecoration(
            labelText: 'Subcategory *',
            border: OutlineInputBorder(),
          ),
          items: _selectedCategory != null 
            ? AdminDropdownData.getSubcategoriesForCategory(_selectedCategory!).map((subcategory) {
                return DropdownMenuItem(value: subcategory, child: Text(subcategory));
              }).toList()
            : [],
          onChanged: _selectedCategory != null ? (value) {
            setState(() {
              _selectedSubcategory = value;
            });
          } : null,
          validator: (value) => value == null ? 'Required' : null,
        ),
      ],
    );
  }

  Widget _buildClassificationSection() {
    return _buildSection(
      title: 'Product Classification',
      children: [
        SwitchListTile(
          title: const Text('New In'),
          subtitle: const Text('Show in New Arrivals section'),
          value: _isNewIn,
          onChanged: (value) => setState(() => _isNewIn = value),
        ),
        SwitchListTile(
          title: const Text('Featured'),
          subtitle: const Text('Show in Featured section'),
          value: _isFeatured,
          onChanged: (value) => setState(() => _isFeatured = value),
        ),
        SwitchListTile(
          title: const Text('Bestseller'),
          subtitle: const Text('Mark as bestselling item'),
          value: _isBestseller,
          onChanged: (value) => setState(() => _isBestseller = value),
        ),
      ],
    );
  }

  Widget _buildVariantsSection() {
    return _buildSection(
      title: 'Product Variants',
      children: [
        _buildMultiSelectChips(
          title: 'Available Sizes',
          selectedItems: _selectedSizes,
          availableItems: AdminDropdownData.sizes,
          onSelectionChanged: (items) => setState(() => _selectedSizes = items),
        ),
        const SizedBox(height: 16),
        _buildMultiSelectChips(
          title: 'Available Colors',
          selectedItems: _selectedColors,
          availableItems: AdminDropdownData.colors,
          onSelectionChanged: (items) => setState(() => _selectedColors = items),
        ),
        const SizedBox(height: 16),
        _buildMultiSelectChips(
          title: 'Tags',
          selectedItems: _selectedTags,
          availableItems: AdminDropdownData.commonTags,
          onSelectionChanged: (items) => setState(() => _selectedTags = items),
        ),
      ],
    );
  }

  Widget _buildInventorySection() {
    return _buildSection(
      title: 'Inventory & Status',
      children: [
        TextFormField(
          controller: _stockController,
          decoration: const InputDecoration(
            labelText: 'Stock Quantity *',
            border: OutlineInputBorder(),
          ),
          keyboardType: TextInputType.number,
          validator: (value) {
            if (value?.isEmpty == true) return 'Required';
            if (int.tryParse(value!) == null) return 'Invalid quantity';
            return null;
          },
        ),
        const SizedBox(height: 16),
        SwitchListTile(
          title: const Text('Active'),
          subtitle: const Text('Product is visible to customers'),
          value: _isActive,
          onChanged: (value) => setState(() => _isActive = value),
        ),
      ],
    );
  }

  Widget _buildImagesSection() {
    return _buildSection(
      title: 'Product Images',
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              Icon(Icons.cloud_upload, size: 48, color: Colors.grey.shade400),
              const SizedBox(height: 8),
              Text('Tap to upload images', style: TextStyle(color: Colors.grey.shade600)),
              const SizedBox(height: 8),
              if (_imageUrls.isNotEmpty) ...[
                Text('${_imageUrls.length} images selected'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: _imageUrls.map((url) => Chip(
                    label: Text('Image ${_imageUrls.indexOf(url) + 1}'),
                    onDeleted: () => setState(() => _imageUrls.remove(url)),
                  )).toList(),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSection({required String title, required List<Widget> children}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        ...children,
      ],
    );
  }

  Widget _buildMultiSelectChips({
    required String title,
    required List<String> selectedItems,
    required List<String> availableItems,
    required Function(List<String>) onSelectionChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: availableItems.map((item) {
            final isSelected = selectedItems.contains(item);
            return FilterChip(
              label: Text(item),
              selected: isSelected,
              onSelected: (selected) {
                final newItems = List<String>.from(selectedItems);
                if (selected) {
                  newItems.add(item);
                } else {
                  newItems.remove(item);
                }
                onSelectionChanged(newItems);
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  void _saveProduct() {
    if (!_formKey.currentState!.validate()) return;    final productData = ProductFormData(
      id: widget.initialData?.id,
      name: _nameController.text,
      description: _descriptionController.text,
      price: double.parse(_priceController.text),
      images: _imageUrls,
      brand: _selectedBrand!,
      category: _selectedCategory!,
      subcategory: _selectedSubcategory!,
      isNewIn: _isNewIn,
      isFeatured: _isFeatured,
      isBestseller: _isBestseller,
      stock: int.parse(_stockController.text),
      isActive: _isActive,
      sizes: _selectedSizes,
      colors: _selectedColors,
      tags: _selectedTags,
    );

    // Here you would save to your backend
    // ref.read(adminProductsProvider.notifier).saveProduct(productData);
    debugPrint('Saving product: ${productData.toJson()}');
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Product saved successfully!')),
    );
    
    widget.onSaved?.call();
  }
}
