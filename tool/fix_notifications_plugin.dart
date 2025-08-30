import 'dart:io';
import 'package:logger/logger.dart';

void main() async {
  final logger = Logger();

  // Path to the problematic file in the pub cache - using the specific path from the error message
  final pluginPath =
      'C:\\Users\\Administrator\\AppData\\Local\\Pub\\Cache\\hosted\\pub.dev\\flutter_local_notifications-16.3.3\\android\\src\\main\\java\\com\\dexterous\\flutterlocalnotifications\\FlutterLocalNotificationsPlugin.java';

  final file = File(pluginPath);
  if (await file.exists()) {
    String content = await file.readAsString();

    // Fix the ambiguous reference by explicitly casting to Bitmap
    if (content.contains('bigPictureStyle.bigLargeIcon(null);')) {
      content = content.replaceAll(
        'bigPictureStyle.bigLargeIcon(null);',
        'bigPictureStyle.bigLargeIcon((android.graphics.Bitmap) null);',
      );

      await file.writeAsString(content);
      logger.i('✅ Successfully patched flutter_local_notifications plugin!');
      logger.i('Now try running "flutter build apk" again');
    } else {
      logger.w('⚠️ Could not find the problematic code in the plugin file.');
      logger.w(
        'The file structure might have changed. Please check the file manually.',
      );
    }
  } else {
    logger.e('❌ Could not find the plugin file at $pluginPath');
    logger.e(
      'The file may be located in a different directory in your pub cache.',
    );
  }
}
