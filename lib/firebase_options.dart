import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) throw UnsupportedError('Web not configured');
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError('This project is iOS-only for now');
    }
  }

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDnhGKxS4sSTD79AZUikHyFBvwaTrvDHyk',
    appId: '1:842202978286:ios:be859c56427d8134eea0ff',
    messagingSenderId: '842202978286',
    projectId: 'are-you-free-8bf16',
    iosBundleId: 'com.ateto.urfree',
  );
}
