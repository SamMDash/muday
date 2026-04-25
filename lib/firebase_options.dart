import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'core/config/flavor_config.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return _getAndroidOptions();
      case TargetPlatform.iOS:
        return _getIosOptions();
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for Linux.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  /// Get Android Firebase options based on current flavor
  static FirebaseOptions _getAndroidOptions() {
    if (flavorConfig.flavor == AppFlavor.debug) {
      return androidDebug;
    }
    return androidProd;
  }

  /// Get iOS Firebase options based on current flavor
  static FirebaseOptions _getIosOptions() {
    if (flavorConfig.flavor == AppFlavor.debug) {
      return iosDebug;
    }
    return iosProd;
  }

  /// Production Android Firebase configuration
  static const FirebaseOptions androidProd = FirebaseOptions(
    apiKey: 'AIzaSyCprr0f47-hJojqj-TYpsMXq9k77UoB2i8',
    appId: '1:653942563454:android:d880733e579739cd4dae2f',
    messagingSenderId: '653942563454',
    projectId: 'zemen-ecommerce',
    storageBucket: 'zemen-ecommerce.firebasestorage.app',
  );

  /// Debug Android Firebase configuration
  /// Currently uses same project - can be changed to separate Firebase project if needed
  static const FirebaseOptions androidDebug = FirebaseOptions(
    apiKey: 'AIzaSyCprr0f47-hJojqj-TYpsMXq9k77UoB2i8',
    appId: '1:653942563454:android:d880733e579739cd4dae2f',
    messagingSenderId: '653942563454',
    projectId: 'zemen-ecommerce',
    storageBucket: 'zemen-ecommerce.firebasestorage.app',
  );

  /// Production iOS Firebase configuration
  static const FirebaseOptions iosProd = FirebaseOptions(
    apiKey: 'AIzaSyBgUdzN-mrbRMz0W4Ps2NEAX6K8LNTMcJE',
    appId: '1:653942563454:ios:eb1bbdedc2c1458b4dae2f',
    messagingSenderId: '653942563454',
    projectId: 'zemen-ecommerce',
    storageBucket: 'zemen-ecommerce.firebasestorage.app',
    iosBundleId: 'com.hibir.zemen',
  );

  /// Debug iOS Firebase configuration
  /// Currently uses same project - can be changed to separate Firebase project if needed
  static const FirebaseOptions iosDebug = FirebaseOptions(
    apiKey: 'AIzaSyBgUdzN-mrbRMz0W4Ps2NEAX6K8LNTMcJE',
    appId: '1:653942563454:ios:eb1bbdedc2c1458b4dae2f',
    messagingSenderId: '653942563454',
    projectId: 'zemen-ecommerce',
    storageBucket: 'zemen-ecommerce.firebasestorage.app',
    iosBundleId: 'com.hibir.zemen.debug',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDg2qLeaZ5TklSvw1yFRaTbmIVM_rl2kiM',
    appId: '1:653942563454:web:5e87f670874307b64dae2f',
    messagingSenderId: '653942563454',
    projectId: 'zemen-ecommerce',
    authDomain: 'zemen-ecommerce.firebaseapp.com',
    storageBucket: 'zemen-ecommerce.firebasestorage.app',
    measurementId: 'G-76T50B8QRX',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyBgUdzN-mrbRMz0W4Ps2NEAX6K8LNTMcJE',
    appId: '1:653942563454:ios:eb1bbdedc2c1458b4dae2f',
    messagingSenderId: '653942563454',
    projectId: 'zemen-ecommerce',
    storageBucket: 'zemen-ecommerce.firebasestorage.app',
    iosBundleId: 'com.hibir.zemen',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyDg2qLeaZ5TklSvw1yFRaTbmIVM_rl2kiM',
    appId: '1:653942563454:web:5ff8b44ab193c5b74dae2f',
    messagingSenderId: '653942563454',
    projectId: 'zemen-ecommerce',
    authDomain: 'zemen-ecommerce.firebaseapp.com',
    storageBucket: 'zemen-ecommerce.firebasestorage.app',
    measurementId: 'G-JX5ZXFKH46',
  );
}