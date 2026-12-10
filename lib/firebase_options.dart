import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (defaultTargetPlatform == TargetPlatform.iOS) return ios;
    throw UnsupportedError('Gemini camera is available on iPhone only.');
  }

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: "AIzaSyD5pg4M2bs1CA8eThc335nFqVlLGRwolr0",
    appId: "1:570729739780:ios:e214634823972e67af2751",
    messagingSenderId: "570729739780",
    projectId: "setshot-camera-ai-2026",
    storageBucket: "setshot-camera-ai-2026.firebasestorage.app",
    iosBundleId: "com.cliplift.app",
  );
}
