import 'package:flutter/material.dart';

/// A widget that displays text that can be expanded if it exceeds a certain number of lines.
class ExpandableText extends StatefulWidget {
  /// The text to display.
  final String text;

  /// The maximum number of lines to display when the text is not expanded.
  final int maxLines;

  /// The style to use for the text.
  final TextStyle? style;

  /// The text to display for the "read more" button.
  final String expandText;

  /// The text to display for the "read less" button.
  final String collapseText;

  /// The style to use for the "read more" and "read less" buttons.
  final TextStyle? linkStyle;

  /// The animation duration for expanding/collapsing.
  final Duration animationDuration;

  const ExpandableText(
    this.text, {
    super.key,
    this.maxLines = 3,
    this.style,
    this.expandText = 'Read more',
    this.collapseText = 'Read less',
    this.linkStyle,
    this.animationDuration = const Duration(milliseconds: 300),
  });

  @override
  State<ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<ExpandableText>
    with SingleTickerProviderStateMixin {
  bool _isExpanded = false;
  late TextPainter _textPainter;
  late AnimationController _animationController;
  late Animation<double> _animation;
  bool? _isExpandable;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: widget.animationDuration,
    );
    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkIfExpandable();
    });
  }

  @override
  void didUpdateWidget(ExpandableText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _checkIfExpandable();
      });
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _checkIfExpandable() {
    // Create a TextPainter to check if the text overflows
    final textSpan = TextSpan(text: widget.text, style: widget.style);

    _textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
      maxLines: widget.maxLines,
    );

    // Layout with the available width
    final Size size = MediaQuery.of(context).size;
    _textPainter.layout(maxWidth: size.width - 32); // Adjust for padding

    // Check if the text overflows
    final isExpandable = _textPainter.didExceedMaxLines;
    setState(() {
      _isExpandable = isExpandable;
    });
  }

  @override
  Widget build(BuildContext context) {
    final defaultLinkStyle = TextStyle(
      color: Theme.of(context).colorScheme.primary,
      fontWeight: FontWeight.bold,
    );

    final effectiveLinkStyle = widget.linkStyle ?? defaultLinkStyle;

    if (_isExpandable == null) {
      // Still checking if expandable, show the text as is for now
      return Text(widget.text, style: widget.style);
    }

    if (_isExpandable == false) {
      // Not expandable, just show the text
      return Text(widget.text, style: widget.style);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSize(
          duration: widget.animationDuration,
          curve: Curves.easeInOut,
          child: ConstrainedBox(
            constraints:
                _isExpanded
                    ? const BoxConstraints()
                    : BoxConstraints(maxHeight: _textPainter.height),
            child: Text(
              widget.text,
              style: widget.style,
              overflow: TextOverflow.fade,
              softWrap: true,
            ),
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () {
            setState(() {
              _isExpanded = !_isExpanded;
              if (_isExpanded) {
                _animationController.forward();
              } else {
                _animationController.reverse();
              }
            });
          },
          child: Row(
            children: [
              Text(
                _isExpanded ? widget.collapseText : widget.expandText,
                style: effectiveLinkStyle,
              ),
              const SizedBox(width: 4),
              AnimatedBuilder(
                animation: _animation,
                builder: (context, child) {
                  return Transform.rotate(
                    angle: _animation.value * 3.14,
                    child: child,
                  );
                },
                child: Icon(
                  Icons.arrow_downward,
                  size: 16,
                  color: effectiveLinkStyle.color,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
