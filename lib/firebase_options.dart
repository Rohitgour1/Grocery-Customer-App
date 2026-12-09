import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions have not been configured for web - '
        'you can reconfigure this by running the FlutterFire CLI again.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for macos - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.windows:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for windows - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBYKLHsfbh_V-hGRwvmAFFwKKvaMIEQTXM',
    appId: '1:282836462998:android:b8a465fc150997b77041b7',
    messagingSenderId: '282836462998',
    projectId: 'cl-3719---otw-grocers',
    storageBucket: 'cl-3719---otw-grocers.firebasestorage.app',
  );
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBwCXi-I2AYlpM72sSifvJuRyJCEPRTrbE',
    appId: '1:282836462998:ios:1ca9308338f896f77041b7',
    messagingSenderId: '282836462998',
    projectId: 'cl-3719---otw-grocers',
    storageBucket: 'cl-3719---otw-grocers.firebasestorage.app',
    iosClientId: '282836462998-sq42dn6m0a6o3ema0bm7pb6gj7086r71.apps.googleusercontent.com',
    iosBundleId: 'com.otwgrocers.customer',
  );
}