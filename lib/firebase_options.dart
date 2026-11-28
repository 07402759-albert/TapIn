// GENERATED FILE — DO NOT EDIT BY HAND.
//
// This is a PLACEHOLDER so the project compiles before your own Firebase
// project exists. Replace it with the real file by running, in this folder:
//
//     flutterfire configure
//
// (or: flutterfire configure --project=<your-firebase-project-id>)
//
// That command overwrites this file with the values of YOUR Firebase project,
// and also writes android/app/google-services.json (Android) and
// ios/Runner/GoogleService-Info.plist (iOS) for you.
//
// With the placeholder values below the app builds and opens, but sign-in and
// Firestore calls fail with "API key not valid" — that is expected until you
// run flutterfire configure.
//
// ignore_for_file: type=lint

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'TapIn targets Android and iOS; the web platform is not configured.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
      case TargetPlatform.linux:
      case TargetPlatform.windows:
      case TargetPlatform.fuchsia:
        throw UnsupportedError(
          'TapIn is a phone app. Run it on Android or iOS.',
        );
    }
  }

  // TODO(mark): replace this whole file with `flutterfire configure` output.

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBzf1_lzWGB15uSLWOu72huYJ5NGtBTyk8',
    appId: '1:947194049543:android:989f29915bb0b4488b66a2',
    messagingSenderId: '947194049543',
    projectId: 'tapin-fb528',
    storageBucket: 'tapin-fb528.firebasestorage.app',
  );
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBLhB51j1mwJAqf2A-SD87tnVq2zGx3kAY',
    appId: '1:947194049543:ios:3ba9e592e18a31918b66a2',
    messagingSenderId: '947194049543',
    projectId: 'tapin-fb528',
    storageBucket: 'tapin-fb528.firebasestorage.app',
    iosBundleId: 'com.tapin.tapin',
  );
}
