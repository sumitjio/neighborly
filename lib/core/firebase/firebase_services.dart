import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../firebase_options.dart';

const useFirebaseEmulators = bool.fromEnvironment('FIREBASE_EMULATORS');
const _emulatorHostOverride = String.fromEnvironment('FIREBASE_EMULATOR_HOST');
const _useAppCheck = bool.fromEnvironment('FIREBASE_APP_CHECK');
const _debugAppCheck = bool.fromEnvironment('FIREBASE_APP_CHECK_DEBUG');
const _recaptchaKey = String.fromEnvironment('FIREBASE_RECAPTCHA_SITE_KEY');
const _emulatorProject = 'demo-neighborly';

class FirebaseServices {
  const FirebaseServices({
    required this.auth,
    required this.firestore,
    required this.storage,
  });

  final FirebaseAuth auth;
  final FirebaseFirestore firestore;
  final FirebaseStorage storage;

  static Future<FirebaseServices> start() async {
    if (useFirebaseEmulators && kReleaseMode && !kIsWeb) {
      throw StateError('Use a debug or profile build with local emulators.');
    }
    // A named emulator app remains isolated when native live config is installed.
    final appName = useFirebaseEmulators
        ? 'neighborly-emulators'
        : defaultFirebaseAppName;
    final existing = Firebase.apps
        .where((app) => app.name == appName)
        .firstOrNull;
    final app =
        existing ??
        await Firebase.initializeApp(
          name: useFirebaseEmulators ? appName : null,
          options: useFirebaseEmulators
              ? const FirebaseOptions(
                  apiKey: 'emulator-only',
                  appId: '1:0:web:0',
                  messagingSenderId: '0',
                  projectId: _emulatorProject,
                  authDomain: 'localhost',
                  storageBucket: 'demo-neighborly.appspot.com',
                )
              : DefaultFirebaseOptions.currentPlatform,
        );
    final auth = FirebaseAuth.instanceFor(app: app);
    final firestore = FirebaseFirestore.instanceFor(app: app);
    final storage = FirebaseStorage.instanceFor(app: app);

    if (useFirebaseEmulators) {
      final host = _emulatorHostOverride.isNotEmpty
          ? _emulatorHostOverride
          : !kIsWeb && defaultTargetPlatform == TargetPlatform.android
          ? '10.0.2.2'
          : '127.0.0.1';
      firestore.settings = const Settings(persistenceEnabled: false);
      firestore.useFirestoreEmulator(host, 8080);
      await auth.useAuthEmulator(host, 9099);
      await storage.useStorageEmulator(host, 9199);
    } else {
      if (!kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS)) {
        firestore.settings = const Settings(persistenceEnabled: true);
      }
      if (_useAppCheck) {
        if (kIsWeb && _recaptchaKey.isEmpty) {
          throw StateError('App Check on web requires a reCAPTCHA site key.');
        }
        await FirebaseAppCheck.instanceFor(app: app).activate(
          providerWeb: _recaptchaKey.isEmpty
              ? null
              : ReCaptchaV3Provider(_recaptchaKey),
          providerAndroid: kDebugMode && _debugAppCheck
              ? const AndroidDebugProvider()
              : const AndroidPlayIntegrityProvider(),
          providerApple: kDebugMode && _debugAppCheck
              ? const AppleDebugProvider()
              : const AppleAppAttestWithDeviceCheckFallbackProvider(),
        );
      }
      if (!kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS)) {
        final crashlytics = FirebaseCrashlytics.instance;
        await crashlytics.setCrashlyticsCollectionEnabled(kReleaseMode);
        if (kReleaseMode) {
          FlutterError.onError = crashlytics.recordFlutterFatalError;
          PlatformDispatcher.instance.onError = (error, stack) {
            crashlytics.recordError(error, stack, fatal: true);
            return true;
          };
        }
      }
    }
    return FirebaseServices(auth: auth, firestore: firestore, storage: storage);
  }
}

final firebaseServicesProvider = Provider<FirebaseServices>((ref) {
  throw StateError('FirebaseServices must be provided during startup.');
});
