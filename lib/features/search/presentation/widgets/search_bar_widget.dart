import 'package:flutter/material.dart';
import '../../../../core/design/app_design_system.dart';
import '../../../../core/design/muday_brand_tokens.dart';
import '../../../../core/design/muday_glass_surface.dart';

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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final searchTint = isDark
        ? MudayBrandTokens.champagne
        : MudayBrandTokens.antiqueGold;

    return Column(
      children: [
        MudayGlassSurface(
          borderRadius: 30,
          blur: 22,
          tintOpacity: isDark ? 0.76 : 0.88,
          shadow: true,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          child: SizedBox(
            height: 54,
            child: TextField(
              controller: widget.controller,
              focusNode: _focusNode,
              textAlignVertical: TextAlignVertical.center,
              decoration: InputDecoration(
                hintText: widget.hintText,
                hintStyle: AppDesignSystem.bodyMedium.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.82),
                  fontWeight: FontWeight.w500,
                ),
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 8, right: 4),
                  child: Icon(
                    Icons.search_rounded,
                    color: AppDesignSystem.warmGold,
                    size: 24,
                  ),
                ),
                prefixIconConstraints: const BoxConstraints(minWidth: 48),
                suffixIcon: widget.controller.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          widget.controller.clear();
                          setState(() {
                            _showSuggestions = false;
                          });
                          widget.onSubmitted('');
                        },
                        icon: Icon(
                          Icons.close_rounded,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          size: 20,
                        ),
                      )
                    : null,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
              ),
              style: AppDesignSystem.bodyMedium.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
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
