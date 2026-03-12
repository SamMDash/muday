import 'package:flutter/material.dart';

/// A simplified version of a multi-select widget that shows items as chips
class MultiSelectWidget<T> extends StatefulWidget {
  /// The list of selected values
  final List<T> selectedValues;

  /// The available items to select from
  final List<MultiSelectItem<T>> items;

  /// Callback when selection changes
  final Function(List<T>) onChanged;

  /// Optional title for the bottom sheet
  final String? title;

  /// Optional button text
  final String buttonText;

  /// Optional hint text
  final String? hintText;

  const MultiSelectWidget({
    super.key,
    required this.selectedValues,
    required this.items,
    required this.onChanged,
    this.title,
    this.buttonText = 'Select Items',
    this.hintText,
  });

  @override
  State<MultiSelectWidget<T>> createState() => _MultiSelectWidgetState<T>();
}

class _MultiSelectWidgetState<T> extends State<MultiSelectWidget<T>> {
  List<T> _selectedItems = [];

  @override
  void initState() {
    super.initState();
    _selectedItems = List.from(widget.selectedValues);
  }

  void _showMultiSelect() async {
    // Initialize with current selection
    _selectedItems = List.from(widget.selectedValues);

    await showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      isScrollControlled: true,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return DraggableScrollableSheet(
              initialChildSize: 0.4,
              minChildSize: 0.3,
              maxChildSize: 0.8,
              expand: false,
              builder: (_, controller) {
                return Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            widget.title ?? 'Select Items',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              widget.onChanged(_selectedItems);
                              Navigator.pop(context);
                            },
                            child: const Text('Done'),
                          ),
                        ],
                      ),
                    ),
                    const Divider(),
                    Expanded(
                      child: ListView.builder(
                        controller: controller,
                        itemCount: widget.items.length,
                        itemBuilder: (context, index) {
                          final item = widget.items[index];
                          return CheckboxListTile(
                            value: _selectedItems.contains(item.value),
                            title: Text(item.display),
                            onChanged: (selected) {
                              setState(() {
                                if (selected == true) {
                                  _selectedItems.add(item.value);
                                } else {
                                  _selectedItems.removeWhere(
                                    (val) => val == item.value,
                                  );
                                }
                              });
                            },
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );

    // Update the parent widget
    widget.onChanged(_selectedItems);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: _showMultiSelect,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade400),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.selectedValues.isEmpty
                      ? (widget.hintText ?? 'Select items')
                      : '${widget.selectedValues.length} items selected',
                  style: TextStyle(
                    color:
                        widget.selectedValues.isEmpty
                            ? Colors.grey.shade600
                            : Colors.black87,
                  ),
                ),
                const Icon(Icons.arrow_drop_down),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children:
              widget.selectedValues.map((item) {
                // Find the display name for the value
                final display =
                    widget.items
                        .firstWhere((element) => element.value == item)
                        .display;

                return Chip(
                  label: Text(display),
                  onDeleted: () {
                    final updatedList = List<T>.from(widget.selectedValues)
                      ..remove(item);
                    widget.onChanged(updatedList);
                  },
                );
              }).toList(),
        ),
      ],
    );
  }
}

/// Item model for the multi-select widget
class MultiSelectItem<T> {
  final T value;
  final String display;

  const MultiSelectItem(this.value, this.display);
}
