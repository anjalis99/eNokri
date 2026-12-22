import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'dart:io' show Platform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (Platform.isAndroid) {
      return android;
    }
    if (Platform.isIOS) {
      return ios;
    }
    throw UnsupportedError(
      'DefaultFirebaseOptions are not supported for this platform.',
    );
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDGwiUEzvceDYKI_gzmnD3ux1NjhD5ZCPo',
    appId: '1:113118633175:android:dd074788dc2d081f286492',
    messagingSenderId: '113118633175',
    projectId: 'oho-enokri',
    storageBucket: 'oho-enokri.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDGwiUEzvceDYKI_gzmnD3ux1NjhD5ZCPo',
    appId: '1:113118633175:ios:dd074788dc2d081f286492',
    messagingSenderId: '113118633175',
    projectId: 'oho-enokri',
    storageBucket: 'oho-enokri.firebasestorage.app',
    iosBundleId: 'com.ohoenokri.user',
  );
}
