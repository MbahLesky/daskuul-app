import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

class FirebaseBootstrap {
  const FirebaseBootstrap._();

  static const bool useEmulators = bool.fromEnvironment(
    'USE_EMULATORS',
    defaultValue: true,
  );

  // Android emulator maps 10.0.2.2 to host loopback 127.0.0.1.
  // For a physical phone over USB, pass --dart-define=EMULATOR_HOST=127.0.0.1
  // after running: adb reverse tcp:9099 tcp:9099 && adb reverse tcp:8080 tcp:8080
  static const String emulatorHost = String.fromEnvironment(
    'EMULATOR_HOST',
    defaultValue: '10.0.2.2',
  );

  static const String projectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
    defaultValue: 'demo-daskuul-prototype',
  );

  static const int authEmulatorPort = 9099;
  static const int firestoreEmulatorPort = 8080;

  static FirebaseOptions get _emulatorOptions => const FirebaseOptions(
        apiKey: 'demo-api-key',
        appId: '1:000000000000:android:daskuuldemo',
        messagingSenderId: '000000000000',
        projectId: projectId,
        storageBucket: '$projectId.appspot.com',
      );

  static Future<void> initialize() async {
    if (Firebase.apps.isEmpty) {
      if (useEmulators) {
        await Firebase.initializeApp(options: _emulatorOptions);
      } else {
        await Firebase.initializeApp();
      }
    }

    final firestore = FirebaseFirestore.instance;
    if (useEmulators) {
      await FirebaseAuth.instance.useAuthEmulator(emulatorHost, authEmulatorPort);
      firestore.useFirestoreEmulator(emulatorHost, firestoreEmulatorPort);
      firestore.settings = Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
        host: '$emulatorHost:$firestoreEmulatorPort',
        sslEnabled: false,
      );
    } else {
      firestore.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );
    }
  }
}
