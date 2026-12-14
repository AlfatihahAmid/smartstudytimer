import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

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
        return macos;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBPT_9pROEcBcRIvDpVAOLYJ7q59sjejOk',
    appId: '1:83632492709:android:7142a248ef4c45b4b03d4c',
    messagingSenderId: '83632492709',
    projectId: 'smartstudytimer-b9d3f',
    storageBucket: 'smartstudytimer-b9d3f.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBPT_9pROEcBcRIvDpVAOLYJ7q59sjejOk',
    appId: '1:83632492709:ios:7142a248ef4c45b4b03d4c',
    messagingSenderId: '83632492709',
    projectId: 'smartstudytimer-b9d3f',
    storageBucket: 'smartstudytimer-b9d3f.firebasestorage.app',
    iosClientId: '83632492709-abcdef.apps.googleusercontent.com',
    iosBundleId: 'com.example.smartstudytimer',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBPT_9pROEcBcRIvDpVAOLYJ7q59sjejOk',
    appId: '1:83632492709:web:7142a248ef4c45b4b03d4c',
    messagingSenderId: '83632492709',
    projectId: 'smartstudytimer-b9d3f',
    authDomain: 'smartstudytimer-b9d3f.firebaseapp.com',
    storageBucket: 'smartstudytimer-b9d3f.firebasestorage.app',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyBPT_9pROEcBcRIvDpVAOLYJ7q59sjejOk',
    appId: '1:83632492709:ios:7142a248ef4c45b4b03d4c',
    messagingSenderId: '83632492709',
    projectId: 'smartstudytimer-b9d3f',
    storageBucket: 'smartstudytimer-b9d3f.firebasestorage.app',
    iosClientId: '83632492709-abcdef.apps.googleusercontent.com',
    iosBundleId: 'com.example.smartstudytimer',
  );
}