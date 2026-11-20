import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Firebase project settings.
///
/// The values below point at a **demo project**: `demo-clinic-booking`. A
/// project id beginning with `demo-` is the identifier the Firebase Local
/// Emulator Suite reserves for offline work, so the application can talk to a
/// real Firestore and a real Authentication service running on this machine
/// without any cloud account and without any key that could be misused.
///
/// For the live clinic project this file is replaced by the FlutterFire CLI:
///
///     dart pub global activate flutterfire_cli
///     flutterfire configure
///
/// That command signs in to the Firebase account, registers the Android and
/// web applications and rewrites this file with the real identifiers. Running
/// it is a step for the account owner, which is why the generated file is not
/// committed here.
class DefaultFirebaseOptions {
  const DefaultFirebaseOptions._();

  static const String projectId = 'demo-clinic-booking';

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        // iOS, macOS, Windows and Linux are not configured for this project:
        // the brief asks for Android, and the web build is used for the
        // screenshots in the report.
        throw UnsupportedError(
          'Firebase is configured for Android and web only. '
          'Run flutterfire configure to add this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'demo-api-key',
    appId: '1:000000000000:web:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: projectId,
    authDomain: 'demo-clinic-booking.firebaseapp.com',
    storageBucket: 'demo-clinic-booking.appspot.com',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'demo-api-key',
    appId: '1:000000000000:android:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: projectId,
    storageBucket: 'demo-clinic-booking.appspot.com',
  );
}
