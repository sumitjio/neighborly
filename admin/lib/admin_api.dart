import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

class AdminApi {
  const AdminApi(this.auth, this._functions);
  final FirebaseAuth auth;
  final FirebaseFunctions _functions;

  static Future<AdminApi> start() async {
    const emulated = bool.fromEnvironment('FIREBASE_EMULATORS');
    const appCheck = String.fromEnvironment('FIREBASE_RECAPTCHA_SITE_KEY');
    if (!emulated && appCheck.isEmpty) {
      throw UnsupportedError(
        'The admin web app requires a Firebase App Check site key.',
      );
    }
    final name = emulated
        ? 'neighborly-admin-emulator'
        : defaultFirebaseAppName;
    final existing = Firebase.apps.where((app) => app.name == name).firstOrNull;
    final app =
        existing ??
        await Firebase.initializeApp(
          name: emulated ? name : null,
          options: emulated
              ? const FirebaseOptions(
                  apiKey: 'emulator-only',
                  appId: '1:0:web:1',
                  messagingSenderId: '0',
                  projectId: 'demo-neighborly',
                  authDomain: 'localhost',
                )
              : DefaultFirebaseOptions.currentPlatform,
        );
    final auth = FirebaseAuth.instanceFor(app: app);
    final functions = FirebaseFunctions.instanceFor(app: app);
    if (emulated) {
      await auth.useAuthEmulator('127.0.0.1', 9099);
      functions.useFunctionsEmulator('127.0.0.1', 5001);
    } else {
      await FirebaseAppCheck.instanceFor(app: app)
          .activate(providerWeb: ReCaptchaV3Provider(appCheck));
    }
    return AdminApi(auth, functions);
  }

  Future<Map<String, dynamic>> call(
    String function, [
    Map<String, dynamic>? data,
  ]) async {
    final result = await _functions.httpsCallable(function).call(data);
    return Map<String, dynamic>.from(result.data as Map);
  }
}
