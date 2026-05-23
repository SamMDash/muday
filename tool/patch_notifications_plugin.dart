import 'dart:async';
import 'dart:io';

import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:logger/logger.dart';

Future<void> main() async {
  final logger = Logger();
  
  // Get the path to the notification plugin file
  final cacheDir = await getTemporaryDirectory();
  final pluginPath = join(
      cacheDir.path,
      '..',
      'Cache',
      'hosted',
      'pub.dev',
      'flutter_local_notifications-16.3.3',
      'android',
      'src',
      'main',
      'java',
      'com',
      'dexterous',
      'flutterlocalnotifications',
      'FlutterLocalNotificationsPlugin.java');

  // Read the file content
  final file = File(pluginPath);
  if (await file.exists()) {
    String content = await file.readAsString();

    // Fix the ambiguous reference by explicitly specifying Bitmap type
    content = content.replaceAll(
      'bigPictureStyle.bigLargeIcon(null);',
      'bigPictureStyle.bigLargeIcon((android.graphics.Bitmap) null);'
    );

    // Write back the modified content
    await file.writeAsString(content);
    logger.i('Successfully patched flutter_local_notifications plugin');
  } else {
    logger.e('Could not find the plugin file at $pluginPath');
  }
}