import 'package:flutter/material.dart';

class ScreenSize {
  static Map<String, dynamic> calculateScreenSize(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    const cardMargin = 10.0;
    final numColumns = width > 768 ? 6 : width > 480 ? 5 : 4;
    final cardWidth = (width - (numColumns + 1) * cardMargin) / numColumns;
    final cardHeight = cardWidth * 1.5;

    return {
      'cardMargin': cardMargin,
      'numColumns': numColumns,
      'cardWidth': cardWidth,
      'cardHeight': cardHeight,
    };
  }
}