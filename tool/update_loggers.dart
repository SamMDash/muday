#!/usr/bin/env dart

import 'dart:io';

/// Script to replace logger instances throughout the codebase
/// This will help reduce the verbose logging output
void main() async {
  final workspaceDir = Directory('.');
  final dartFiles = await _findDartFiles(workspaceDir);

  stdout.writeln('Found ${dartFiles.length} Dart files');

  int filesModified = 0;

  for (final file in dartFiles) {
    if (await _processFile(file)) {
      filesModified++;
    }
  }

  stdout.writeln('Modified $filesModified files');
}

Future<List<File>> _findDartFiles(Directory dir) async {
  final dartFiles = <File>[];

  await for (final entity in dir.list(recursive: true)) {
    if (entity is File && entity.path.endsWith('.dart')) {
      // Skip generated files and test files for now
      if (!entity.path.contains('.g.dart') &&
          !entity.path.contains('.freezed.dart') &&
          !entity.path.contains('_test.dart')) {
        dartFiles.add(entity);
      }
    }
  }

  return dartFiles;
}

Future<bool> _processFile(File file) async {
  final content = await file.readAsString();
  var newContent = content;
  bool modified = false;

  // Replace logger import
  if (newContent.contains("import 'package:logger/logger.dart';")) {
    newContent = newContent.replaceAll(
      "import 'package:logger/logger.dart';",
      "import 'package:zemen/core/utils/app_logger.dart';",
    );
    modified = true;
  }

  // Replace logger initialization patterns
  final patterns = [
    RegExp(r'final logger = Logger\(\);'),
    RegExp(r'final Logger logger = Logger\(\);'),
    RegExp(r'final Logger _logger = Logger\(\);'),
    RegExp(r'var logger = Logger\(\);'),
    RegExp(r'Logger logger = Logger\(\);'),
  ];

  for (final pattern in patterns) {
    if (pattern.hasMatch(newContent)) {
      // Extract the module name from the file path
      final moduleName = _getModuleName(file.path);
      newContent = newContent.replaceAll(
        pattern,
        'final logger = AppLogger.getModuleLogger(\'$moduleName\');',
      );
      modified = true;
    }
  }

  if (modified) {
    await file.writeAsString(newContent);
    stdout.writeln('Modified: ${file.path}');
  }

  return modified;
}

String _getModuleName(String filePath) {
  // Extract a reasonable module name from the file path
  final parts = filePath.split(Platform.pathSeparator);

  // Look for meaningful parts
  for (int i = parts.length - 1; i >= 0; i--) {
    final part = parts[i];
    if (part.contains('_') && part.endsWith('.dart')) {
      return part.replaceAll('_', '').replaceAll('.dart', '');
    }
  }

  // Fallback to filename without extension
  final fileName = parts.last.replaceAll('.dart', '');
  return fileName.replaceAll('_', '');
}
