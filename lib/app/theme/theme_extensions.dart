import 'package:flutter/material.dart';

/// Custom theme extension for semantic colors, spacing, etc.
@immutable
class SemanticColors extends ThemeExtension<SemanticColors> {
  final Color success;
  final Color warning;
  final Color info;

  const SemanticColors({
    required this.success,
    required this.warning,
    required this.info,
  });

  @override
  SemanticColors copyWith({Color? success, Color? warning, Color? info}) {
    return SemanticColors(
      success: success ?? this.success,
      warning: warning ?? this.warning,
      info: info ?? this.info,
    );
  }

  @override
  SemanticColors lerp(ThemeExtension<SemanticColors>? other, double t) {
    if (other is! SemanticColors) return this;
    return SemanticColors(
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      info: Color.lerp(info, other.info, t)!,
    );
  }
}
