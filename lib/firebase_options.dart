// File generated for project tokosaya-63ccf
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Digunakan oleh Firebase.initializeApp() untuk menginisialisasi
/// koneksi ke project Firebase: tokosaya-63ccf.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.windows:
        return windows;
      default:
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAqBtf4s_EVi0d9ZmQb1JnHGwZN8Q3IsGI',
    appId: '1:1007148114599:web:ad334b210d71b6904f7182',
    messagingSenderId: '1007148114599',
    projectId: 'tokosaya-63ccf',
    authDomain: 'tokosaya-63ccf.firebaseapp.com',
    storageBucket: 'tokosaya-63ccf.firebasestorage.app',
    measurementId: 'G-0Y7ZYV4BDB',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAqBtf4s_EVi0d9ZmQb1JnHGwZN8Q3IsGI',
    appId: '1:1007148114599:web:ad334b210d71b6904f7182',
    messagingSenderId: '1007148114599',
    projectId: 'tokosaya-63ccf',
    storageBucket: 'tokosaya-63ccf.firebasestorage.app',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyAqBtf4s_EVi0d9ZmQb1JnHGwZN8Q3IsGI',
    appId: '1:1007148114599:web:ad334b210d71b6904f7182',
    messagingSenderId: '1007148114599',
    projectId: 'tokosaya-63ccf',
    authDomain: 'tokosaya-63ccf.firebaseapp.com',
    storageBucket: 'tokosaya-63ccf.firebasestorage.app',
    measurementId: 'G-0Y7ZYV4BDB',
  );
}
