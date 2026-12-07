import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Firebase settings. demo- is the emulator project id.
class DefaultFirebaseOptions {
  const DefaultFirebaseOptions._();


  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'Firebase is configured for Android and web only. '
          'Run flutterfire configure to add this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyB3lgKV8OHySQ3OVyFPJpHNOuDtGNtfy2c',
    appId: '1:806093567007:web:7238ba317a61c8e5a3912a',
    messagingSenderId: '806093567007',
    projectId: 'clinic-booking-ddc3b',
    authDomain: 'clinic-booking-ddc3b.firebaseapp.com',
    storageBucket: 'clinic-booking-ddc3b.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAa7XEziH-3dzFvUYjYs-LbPOT2-Cyoj6s',
    appId: '1:806093567007:android:80268a87b44e01a1a3912a',
    messagingSenderId: '806093567007',
    projectId: 'clinic-booking-ddc3b',
    storageBucket: 'clinic-booking-ddc3b.firebasestorage.app',
  );
}
