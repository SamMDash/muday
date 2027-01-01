import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../../core/design/app_design_system.dart';

/// Product form field validators
class ProductFormValidators {
  /// Validates product name
  static String? validateProductName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Product name is required';
    }
    if (value.trim().length < 3) {
      return 'Product name must be at least 3 characters';
    }
    if (value.trim().length > 160) {
      return 'Product name must not exceed 160 characters';
    }
    return null;
  }

  /// Validates product description
  static String? validateDescription(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Description is required';
    }
    if (value.trim().length < 20) {
      return 'Description must be at least 20 characters';
    }
    if (value.trim().length > 2000) {
      return 'Description must not exceed 2000 characters';
    }
    return null;
  }

  /// Validates product price
  static String? validatePrice(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Price is required';
    }
    try {
      final price = double.parse(value.trim());
      if (!price.isFinite || price <= 0) {
        return 'Price must be greater than 0';
      }
      if (price > 999999999.99) {
        return 'Price is too high';
      }
      return null;
    } catch (e) {
      return 'Please enter a valid price';
    }
  }

  /// Validates stock quantity
  static String? validateStock(String? value) {
    // Exact quantity is optional; availability is managed separately.
    if (value == null || value.trim().isEmpty) return null;
    try {
      final stock = int.parse(value);
      if (stock <= 0) {
        return 'Enter a quantity above zero, or choose Out of stock';
      }
      return null;
    } catch (e) {
      return 'Please enter a valid stock quantity';
    }
  }

  /// Validates SKU
  static String? validateSku(String? value) {
    if (value == null || value.isEmpty) {
      return 'SKU is required';
    }
    if (value.length < 3) {
      return 'SKU must be at least 3 characters';
    }
    if (value.length > 50) {
      return 'SKU must not exceed 50 characters';
    }
    if (!RegExp(r'^[a-zA-Z0-9\-_]+$').hasMatch(value)) {
      return 'SKU can only contain letters, numbers, hyphens, and underscores';
    }
    return null;
  }

  /// Validates brand
  static String? validateBrand(String? value) {
    if (value == null || value.isEmpty) {
      return 'Brand is required';
    }
    if (value.length < 2) {
      return 'Brand must be at least 2 characters';
    }
    if (value.length > 100) {
      return 'Brand must not exceed 100 characters';
    }
    return null;
  }

  /// Validates product discount percentage
  static String? validateDiscount(String? value) {
    if (value == null || value.isEmpty) {
      return null; // Discount is optional
    }
    try {
      final discount = double.parse(value);
      if (discount < 0) {
        return 'Discount cannot be negative';
      }
      if (discount > 100) {
        return 'Discount cannot exceed 100%';
      }
      return null;
    } catch (e) {
      return 'Please enter a valid discount percentage';
    }
  }

  /// Validates category selection
  static String? validateCategory(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please select a category';
    }
    return null;
  }

  /// Validates that at least one image is selected
  static String? validateImages(List<dynamic>? images) {
    if (images == null || images.isEmpty) {
      return 'At least one product image is required';
    }
    return null;
  }

  /// Get validation hint text
  static String getValidationHint(String fieldName) {
    switch (fieldName) {
      case 'name':
        return 'Name should be clear and descriptive (3-200 chars)';
      case 'description':
        return 'Describe your product details (20-2000 chars)';
      case 'price':
        return 'Set a competitive price';
      case 'discount':
        return 'Optional: Discount percentage (0-100%)';
      case 'stock':
        return 'Current inventory count';
      case 'sku':
        return 'Unique product identifier';
      case 'brand':
        return 'Brand or manufacturer name';
      case 'category':
        return 'Product category for organizing';
      default:
        return '';
    }
  }
}

/// Enhanced text form field with live validation feedback
class EnhancedTextFormField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? helperText;
  final FormFieldValidator<String>? validator;
  final TextInputType keyboardType;
  final int maxLines;
  final int minLines;
  final int? maxLength;
  final TextCapitalization textCapitalization;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final bool readOnly;
  final void Function(String)? onChanged;
  final bool required;
  final List<TextInputFormatter>? inputFormatters;

  const EnhancedTextFormField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.helperText,
    this.validator,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
    this.minLines = 1,
    this.maxLength,
    this.textCapitalization = TextCapitalization.none,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.readOnly = false,
    this.onChanged,
    this.required = false,
    this.inputFormatters,
  });

  @override
  State<EnhancedTextFormField> createState() => _EnhancedTextFormFieldState();
}

class _EnhancedTextFormFieldState extends State<EnhancedTextFormField> {
  String? _errorText;
  bool _touched = false;
  bool _isDirty = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_validateField);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_validateField);
    super.dispose();
  }

  void _validateField() {
    if (!_touched) return;

    if (widget.validator != null) {
      final error = widget.validator!(widget.controller.text);
      setState(() {
        _errorText = error;
      });
    }
  }

  void _handleChanged(String value) {
    setState(() => _isDirty = true);
    if (_touched) {
      _validateField();
    }
    widget.onChanged?.call(value);
  }

  void _handleFocusChange(bool hasFocus) {
    if (hasFocus) {
      setState(() => _touched = true);
    }
    _validateField();
  }

  @override
  Widget build(BuildContext context) {
    final hasError = _errorText != null && _touched;
    final hasValue = widget.controller.text.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label with required indicator
        Row(
          children: [
            Text(
              widget.label,
              style: AppDesignSystem.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            if (widget.required)
              const Text(
                ' *',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),

        // Text field with focus/error styling
        Focus(
          onFocusChange: _handleFocusChange,
          child: TextFormField(
            controller: widget.controller,
            readOnly: widget.readOnly,
            decoration: InputDecoration(
              hintText: widget.hint ?? widget.helperText,
              hintStyle: AppDesignSystem.bodyMedium.copyWith(
                color: Colors.grey[500],
              ),
              prefixIcon: widget.prefixIcon,
              suffixIcon: _buildSuffixIcon(hasValue, hasError),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: hasError ? Colors.red : Colors.grey[300]!,
                  width: hasError ? 2 : 1,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: hasError ? Colors.red : Colors.black,
                  width: 2,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.red, width: 2),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.red, width: 2),
              ),
              filled: true,
              fillColor: hasError ? Colors.red.withValues(alpha: 0.05) : null,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              counterText: '',
              errorText: null, // We'll show error below
            ),
            keyboardType: widget.keyboardType,
            maxLines: widget.obscureText ? 1 : widget.maxLines,
            minLines: widget.minLines,
            maxLength: widget.maxLength,
            textCapitalization: widget.textCapitalization,
            obscureText: widget.obscureText,
            inputFormatters: widget.inputFormatters,
            onChanged: _handleChanged,
            validator: (_) => null, // We handle validation manually
          ),
        ),

        // Error message or helper text
        const SizedBox(height: 6),
        if (hasError)
          Row(
            children: [
              const Icon(Icons.error_outline, size: 16, color: Colors.red),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _errorText ?? '',
                  style: AppDesignSystem.bodySmall.copyWith(
                    color: Colors.red,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          )
        else if (widget.helperText != null)
          Text(
            widget.helperText ?? '',
            style: AppDesignSystem.bodySmall.copyWith(color: Colors.grey[600]),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),

        // Character count for text with maxLength
        if (widget.maxLength != null && _isDirty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '${widget.controller.text.length}/${widget.maxLength}',
              style: AppDesignSystem.bodySmall.copyWith(
                color: Colors.grey[500],
              ),
            ),
          ),
      ],
    );
  }

  Widget? _buildSuffixIcon(bool hasValue, bool hasError) {
    if (hasError) {
      return const Icon(Icons.cancel, color: Colors.red, size: 20);
    } else if (hasValue && !widget.obscureText) {
      return const Icon(Icons.check_circle, color: Colors.green, size: 20);
    }
    return widget.suffixIcon;
  }
}

/// Dropdown form field with validation
class EnhancedDropdownFormField<T> extends StatefulWidget {
  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final Function(T?)? onChanged;
  final FormFieldValidator<T>? validator;
  final String? hint;
  final Widget? prefixIcon;
  final bool required;
  final String? emptyValueLabel;

  const EnhancedDropdownFormField({
    super.key,
    required this.label,
    required this.items,
    this.value,
    this.onChanged,
    this.validator,
    this.hint,
    this.prefixIcon,
    this.required = false,
    this.emptyValueLabel,
  });

  @override
  State<EnhancedDropdownFormField<T>> createState() =>
      _EnhancedDropdownFormFieldState<T>();
}

class _EnhancedDropdownFormFieldState<T>
    extends State<EnhancedDropdownFormField<T>> {
  late T? _value;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _value = widget.value;
  }

  void _validateField() {
    if (widget.validator != null) {
      final error = widget.validator!(_value);
      setState(() {
        _errorText = error;
      });
    }
  }

  void _handleChanged(T? newValue) {
    setState(() {
      _value = newValue;
    });
    _validateField();
    widget.onChanged?.call(newValue);
  }

  @override
  Widget build(BuildContext context) {
    final hasError = _errorText != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label with required indicator
        Row(
          children: [
            Text(
              widget.label,
              style: AppDesignSystem.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            if (widget.required)
              const Text(
                ' *',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),

        // Dropdown with error styling
        DropdownButtonFormField<T>(
          initialValue: _value,
          items: widget.items,
          onChanged: _handleChanged,
          decoration: InputDecoration(
            hintText: widget.hint ?? 'Select ${widget.label.toLowerCase()}',
            prefixIcon: widget.prefixIcon,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: hasError ? Colors.red : Colors.grey[300]!,
                width: hasError ? 2 : 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: hasError ? Colors.red : Colors.black,
                width: 2,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Colors.red, width: 2),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Colors.red, width: 2),
            ),
            filled: true,
            fillColor: hasError ? Colors.red.withValues(alpha: 0.05) : null,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            errorText: null, // We'll show error below
          ),
          validator: (_) => null, // We handle validation manually
        ),

        // Error message
        const SizedBox(height: 6),
        if (hasError)
          Row(
            children: [
              const Icon(Icons.error_outline, size: 16, color: Colors.red),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _errorText ?? '',
                  style: AppDesignSystem.bodySmall.copyWith(
                    color: Colors.red,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// Dropdown form field with validation
class EnhancedDropdownFormField<T> extends StatefulWidget {
  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final Function(T?)? onChanged;
  final FormFieldValidator<T>? validator;
  final String? hint;
  final Widget? prefixIcon;
  final bool required;
  final String? emptyValueLabel;

  const EnhancedDropdownFormField({
    super.key,
    required this.label,
    required this.items,
    this.value,
    this.onChanged,
    this.validator,
    this.hint,
    this.prefixIcon,
    this.required = false,
    this.emptyValueLabel,
  });

  @override
  State<EnhancedDropdownFormField<T>> createState() =>
      _EnhancedDropdownFormFieldState<T>();
}

class _EnhancedDropdownFormFieldState<T>
    extends State<EnhancedDropdownFormField<T>> {
  late T? _value;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _value = widget.value;
  }

  void _validateField() {
    if (widget.validator != null) {
      final error = widget.validator!(_value);
      setState(() {
        _errorText = error;
      });
    }
  }

  void _handleChanged(T? newValue) {
    setState(() {
      _value = newValue;
    });
    _validateField();
    widget.onChanged?.call(newValue);
  }

  @override
  Widget build(BuildContext context) {
    final hasError = _errorText != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label with required indicator
        Row(
          children: [
            Text(
              widget.label,
              style: AppDesignSystem.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            if (widget.required)
              const Text(
                ' *',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),

        // Dropdown with error styling
        DropdownButtonFormField<T>(
          initialValue: _value,
          items: widget.items,
          onChanged: _handleChanged,
          decoration: InputDecoration(
            hintText: widget.hint ?? 'Select ${widget.label.toLowerCase()}',
            prefixIcon: widget.prefixIcon,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: hasError ? Colors.red : Colors.grey[300]!,
                width: hasError ? 2 : 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: hasError ? Colors.red : Colors.black,
                width: 2,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Colors.red, width: 2),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Colors.red, width: 2),
            ),
            filled: true,
            fillColor: hasError ? Colors.red.withValues(alpha: 0.05) : null,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            errorText: null, // We'll show error below
          ),
          validator: (_) => null, // We handle validation manually
        ),

        // Error message
        const SizedBox(height: 6),
        if (hasError)
          Row(
            children: [
              const Icon(Icons.error_outline, size: 16, color: Colors.red),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _errorText ?? '',
                  style: AppDesignSystem.bodySmall.copyWith(
                    color: Colors.red,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
      ],
    );
  }
}
).hasMatch(value.trim())) {
      return 'Enter a price with up to two decimal places';
    }
    try {
      final price = double.parse(value.trim());
      if (!price.isFinite || price <= 0) {
        return 'Price must be greater than 0';
      }
      if (price > 999999999.99) {
        return 'Price is too high';
      }
      return null;
    } catch (e) {
      return 'Please enter a valid price';
    }
  }

  /// Validates stock quantity
  static String? validateStock(String? value) {
    // Exact quantity is optional; availability is managed separately.
    if (value == null || value.trim().isEmpty) return null;
    try {
      final stock = int.parse(value);
      if (stock <= 0) {
        return 'Enter a quantity above zero, or choose Out of stock';
      }
      return null;
    } catch (e) {
      return 'Please enter a valid stock quantity';
    }
  }

  /// Validates SKU
  static String? validateSku(String? value) {
    if (value == null || value.isEmpty) {
      return 'SKU is required';
    }
    if (value.length < 3) {
      return 'SKU must be at least 3 characters';
    }
    if (value.length > 50) {
      return 'SKU must not exceed 50 characters';
    }
    if (!RegExp(r'^[a-zA-Z0-9\-_]+$').hasMatch(value)) {
      return 'SKU can only contain letters, numbers, hyphens, and underscores';
    }
    return null;
  }

  /// Validates brand
  static String? validateBrand(String? value) {
    if (value == null || value.isEmpty) {
      return 'Brand is required';
    }
    if (value.length < 2) {
      return 'Brand must be at least 2 characters';
    }
    if (value.length > 100) {
      return 'Brand must not exceed 100 characters';
    }
    return null;
  }

  /// Validates product discount percentage
  static String? validateDiscount(String? value) {
    if (value == null || value.isEmpty) {
      return null; // Discount is optional
    }
    try {
      final discount = double.parse(value);
      if (discount < 0) {
        return 'Discount cannot be negative';
      }
      if (discount > 100) {
        return 'Discount cannot exceed 100%';
      }
      return null;
    } catch (e) {
      return 'Please enter a valid discount percentage';
    }
  }

  /// Validates category selection
  static String? validateCategory(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please select a category';
    }
    return null;
  }

  /// Validates that at least one image is selected
  static String? validateImages(List<dynamic>? images) {
    if (images == null || images.isEmpty) {
      return 'At least one product image is required';
    }
    return null;
  }

  /// Get validation hint text
  static String getValidationHint(String fieldName) {
    switch (fieldName) {
      case 'name':
        return 'Name should be clear and descriptive (3-200 chars)';
      case 'description':
        return 'Describe your product details (20-2000 chars)';
      case 'price':
        return 'Set a competitive price';
      case 'discount':
        return 'Optional: Discount percentage (0-100%)';
      case 'stock':
        return 'Current inventory count';
      case 'sku':
        return 'Unique product identifier';
      case 'brand':
        return 'Brand or manufacturer name';
      case 'category':
        return 'Product category for organizing';
      default:
        return '';
    }
  }
}

/// Enhanced text form field with live validation feedback
class EnhancedTextFormField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? helperText;
  final FormFieldValidator<String>? validator;
  final TextInputType keyboardType;
  final int maxLines;
  final int minLines;
  final int? maxLength;
  final TextCapitalization textCapitalization;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final bool readOnly;
  final void Function(String)? onChanged;
  final bool required;
  final List<TextInputFormatter>? inputFormatters;

  const EnhancedTextFormField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.helperText,
    this.validator,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
    this.minLines = 1,
    this.maxLength,
    this.textCapitalization = TextCapitalization.none,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.readOnly = false,
    this.onChanged,
    this.required = false,
    this.inputFormatters,
  });

  @override
  State<EnhancedTextFormField> createState() => _EnhancedTextFormFieldState();
}

class _EnhancedTextFormFieldState extends State<EnhancedTextFormField> {
  String? _errorText;
  bool _touched = false;
  bool _isDirty = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_validateField);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_validateField);
    super.dispose();
  }

  void _validateField() {
    if (!_touched) return;

    if (widget.validator != null) {
      final error = widget.validator!(widget.controller.text);
      setState(() {
        _errorText = error;
      });
    }
  }

  void _handleChanged(String value) {
    setState(() => _isDirty = true);
    if (_touched) {
      _validateField();
    }
    widget.onChanged?.call(value);
  }

  void _handleFocusChange(bool hasFocus) {
    if (hasFocus) {
      setState(() => _touched = true);
    }
    _validateField();
  }

  @override
  Widget build(BuildContext context) {
    final hasError = _errorText != null && _touched;
    final hasValue = widget.controller.text.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label with required indicator
        Row(
          children: [
            Text(
              widget.label,
              style: AppDesignSystem.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            if (widget.required)
              const Text(
                ' *',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),

        // Text field with focus/error styling
        Focus(
          onFocusChange: _handleFocusChange,
          child: TextFormField(
            controller: widget.controller,
            readOnly: widget.readOnly,
            decoration: InputDecoration(
              hintText: widget.hint ?? widget.helperText,
              hintStyle: AppDesignSystem.bodyMedium.copyWith(
                color: Colors.grey[500],
              ),
              prefixIcon: widget.prefixIcon,
              suffixIcon: _buildSuffixIcon(hasValue, hasError),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: hasError ? Colors.red : Colors.grey[300]!,
                  width: hasError ? 2 : 1,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: hasError ? Colors.red : Colors.black,
                  width: 2,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.red, width: 2),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.red, width: 2),
              ),
              filled: true,
              fillColor: hasError ? Colors.red.withValues(alpha: 0.05) : null,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              counterText: '',
              errorText: null, // We'll show error below
            ),
            keyboardType: widget.keyboardType,
            maxLines: widget.obscureText ? 1 : widget.maxLines,
            minLines: widget.minLines,
            maxLength: widget.maxLength,
            textCapitalization: widget.textCapitalization,
            obscureText: widget.obscureText,
            inputFormatters: widget.inputFormatters,
            onChanged: _handleChanged,
            validator: (_) => null, // We handle validation manually
          ),
        ),

        // Error message or helper text
        const SizedBox(height: 6),
        if (hasError)
          Row(
            children: [
              const Icon(Icons.error_outline, size: 16, color: Colors.red),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _errorText ?? '',
                  style: AppDesignSystem.bodySmall.copyWith(
                    color: Colors.red,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          )
        else if (widget.helperText != null)
          Text(
            widget.helperText ?? '',
            style: AppDesignSystem.bodySmall.copyWith(color: Colors.grey[600]),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),

        // Character count for text with maxLength
        if (widget.maxLength != null && _isDirty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '${widget.controller.text.length}/${widget.maxLength}',
              style: AppDesignSystem.bodySmall.copyWith(
                color: Colors.grey[500],
              ),
            ),
          ),
      ],
    );
  }

  Widget? _buildSuffixIcon(bool hasValue, bool hasError) {
    if (hasError) {
      return const Icon(Icons.cancel, color: Colors.red, size: 20);
    } else if (hasValue && !widget.obscureText) {
      return const Icon(Icons.check_circle, color: Colors.green, size: 20);
    }
    return widget.suffixIcon;
  }
}

/// Dropdown form field with validation
class EnhancedDropdownFormField<T> extends StatefulWidget {
  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final Function(T?)? onChanged;
  final FormFieldValidator<T>? validator;
  final String? hint;
  final Widget? prefixIcon;
  final bool required;
  final String? emptyValueLabel;

  const EnhancedDropdownFormField({
    super.key,
    required this.label,
    required this.items,
    this.value,
    this.onChanged,
    this.validator,
    this.hint,
    this.prefixIcon,
    this.required = false,
    this.emptyValueLabel,
  });

  @override
  State<EnhancedDropdownFormField<T>> createState() =>
      _EnhancedDropdownFormFieldState<T>();
}

class _EnhancedDropdownFormFieldState<T>
    extends State<EnhancedDropdownFormField<T>> {
  late T? _value;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _value = widget.value;
  }

  void _validateField() {
    if (widget.validator != null) {
      final error = widget.validator!(_value);
      setState(() {
        _errorText = error;
      });
    }
  }

  void _handleChanged(T? newValue) {
    setState(() {
      _value = newValue;
    });
    _validateField();
    widget.onChanged?.call(newValue);
  }

  @override
  Widget build(BuildContext context) {
    final hasError = _errorText != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label with required indicator
        Row(
          children: [
            Text(
              widget.label,
              style: AppDesignSystem.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            if (widget.required)
              const Text(
                ' *',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),

        // Dropdown with error styling
        DropdownButtonFormField<T>(
          initialValue: _value,
          items: widget.items,
          onChanged: _handleChanged,
          decoration: InputDecoration(
            hintText: widget.hint ?? 'Select ${widget.label.toLowerCase()}',
            prefixIcon: widget.prefixIcon,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: hasError ? Colors.red : Colors.grey[300]!,
                width: hasError ? 2 : 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: hasError ? Colors.red : Colors.black,
                width: 2,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Colors.red, width: 2),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Colors.red, width: 2),
            ),
            filled: true,
            fillColor: hasError ? Colors.red.withValues(alpha: 0.05) : null,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            errorText: null, // We'll show error below
          ),
          validator: (_) => null, // We handle validation manually
        ),

        // Error message
        const SizedBox(height: 6),
        if (hasError)
          Row(
            children: [
              const Icon(Icons.error_outline, size: 16, color: Colors.red),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _errorText ?? '',
                  style: AppDesignSystem.bodySmall.copyWith(
                    color: Colors.red,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
      ],
    );
  }
}
