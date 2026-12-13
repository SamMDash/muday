import 'package:flutter/material.dart';
import '../../../../core/design/app_design_system.dart';

/// Professional search bar widget with suggestions
class SearchBarWidget extends StatefulWidget {
  final TextEditingController controller;
  final Function(String) onSubmitted;
  final String hintText;
  final List<String> suggestions;
  final Function(String)? onSuggestionTapped;

  const SearchBarWidget({
    super.key,
    required this.controller,
    required this.onSubmitted,
    this.hintText = 'Search...',
    this.suggestions = const [],
    this.onSuggestionTapped,
  });

  @override
  State<SearchBarWidget> createState() => _SearchBarWidgetState();
}

class _SearchBarWidgetState extends State<SearchBarWidget> {
  final FocusNode _focusNode = FocusNode();
  bool _showSuggestions = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      setState(() {
        _showSuggestions = _focusNode.hasFocus && widget.suggestions.isNotEmpty;
      });
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDesignSystem.radius3XL),
            color: AppDesignSystem.surface,
            border: Border.all(color: AppDesignSystem.outline.withValues(alpha: 0.7)),
            boxShadow: [
              BoxShadow(
                color: AppDesignSystem.shadowColor.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: TextField(
            controller: widget.controller,
            focusNode: _focusNode,
            decoration: InputDecoration(
              hintText: widget.hintText,
              hintStyle: AppDesignSystem.bodyMedium.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
              prefixIcon: Icon(
                Icons.search,
                color: AppDesignSystem.onSurfaceVariant,
                size: AppDesignSystem.iconSizeMD,
              ),
              suffixIcon: widget.controller.text.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        widget.controller.clear();
                        widget.onSubmitted('');
                      },
                      icon: Icon(
                        Icons.clear,
                        color: AppDesignSystem.onSurfaceVariant,
                        size: AppDesignSystem.iconSizeSM,
                      ),
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
            ),
            style: AppDesignSystem.bodyMedium,
            textInputAction: TextInputAction.search,
            onSubmitted: (value) {
              _focusNode.unfocus();
              widget.onSubmitted(value.trim());
            },
            onChanged: (value) {
              setState(() {
                _showSuggestions =
                    _focusNode.hasFocus &&
                    widget.suggestions.isNotEmpty &&
                    value.isNotEmpty;
              });
            },
          ),
        ),

        // Suggestions dropdown
        if (_showSuggestions) ...[
          SizedBox(height: AppDesignSystem.spaceXS),
          Container(
            constraints: const BoxConstraints(maxHeight: 200),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppDesignSystem.space2),
              border: Border.all(color: AppDesignSystem.outline),
              color: AppDesignSystem.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: widget.suggestions.length,
              separatorBuilder:
                  (context, index) =>
                      Divider(height: 1, color: AppDesignSystem.outline),
              itemBuilder: (context, index) {
                final suggestion = widget.suggestions[index];
                return ListTile(
                  dense: true,
                  leading: Icon(
                    Icons.search,
                    size: AppDesignSystem.iconSizeSM,
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                  title: Text(suggestion, style: AppDesignSystem.bodyMedium),
                  onTap: () {
                    widget.controller.text = suggestion;
                    _focusNode.unfocus();
                    widget.onSubmitted(suggestion);
                    if (widget.onSuggestionTapped != null) {
                      widget.onSuggestionTapped!(suggestion);
                    }
                  },
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}
