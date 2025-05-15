// Simplified Firebase options file
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default FirebaseOptions for use with your Firebase apps.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        throw UnsupportedError(
          'MacOS is not currently supported. Add macOS options if needed.',
        );
      case TargetPlatform.windows:
        throw UnsupportedError(
          'Windows is not currently supported. Add Windows options if needed.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'Linux is not currently supported. Add Linux options if needed.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: "AIzaSyBCWECZ_Bky2-kTdeiSRhMUu9Q92tubTVU",
    authDomain: "zemen-pro.firebaseapp.com",
    projectId: "zemen-pro",
    storageBucket: "zemen-pro.firebasestorage.app",
    messagingSenderId: "981941409293",
    appId: "1:981941409293:web:b35ba06167614d33346744",
    measurementId: "G-V2BP2WRFGK",
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: "AIzaSyBCWECZ_Bky2-kTdeiSRhMUu9Q92tubTVU",
    appId: "1:981941409293:android:e89a3a9c87dda77d346744",
    messagingSenderId: "981941409293",
    projectId: "zemen-pro",
    storageBucket: "zemen-pro.firebasestorage.app",
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: "AIzaSyBCWECZ_Bky2-kTdeiSRhMUu9Q92tubTVU",
    appId: "1:981941409293:ios:92510a2970f60ed0346744",
    messagingSenderId: "981941409293",
    projectId: "zemen-pro",
    storageBucket: "zemen-pro.firebasestorage.app",
    iosClientId: "981941409293-s728hfoaqmk3rlmvnhide0rplf75s0vp.apps.googleusercontent.com",
  );
}
