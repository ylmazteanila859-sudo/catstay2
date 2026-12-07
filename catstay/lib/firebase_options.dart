import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;

    throw UnsupportedError(
      'Firebase is configured for web only. Run "flutterfire configure" '
      'to add options for this platform.',
    );
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDPfSSh8yVRVo24WddmWfKV3Rw7Vygwc1s',
    appId: '1:705336067913:web:907cad43d8e7eddea17c98',
    messagingSenderId: '705336067913',
    projectId: 'catstay-e38ea',
    authDomain: 'catstay-e38ea.firebaseapp.com',
    storageBucket: 'catstay-e38ea.firebasestorage.app',
    measurementId: 'G-0TQ72FKT5J',
  );
}
