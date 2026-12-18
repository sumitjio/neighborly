import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/neighborly_app.dart';
import 'core/firebase/firebase_services.dart';
import 'core/firebase/push_registration.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NeighborlyBootstrap());
}

class NeighborlyBootstrap extends StatefulWidget {
  const NeighborlyBootstrap({super.key});

  @override
  State<NeighborlyBootstrap> createState() => _NeighborlyBootstrapState();
}

class _NeighborlyBootstrapState extends State<NeighborlyBootstrap> {
  late Future<(FirebaseServices, ThemeMode)> startup = _start();

  Future<(FirebaseServices, ThemeMode)> _start() async {
    try {
      final services = await FirebaseServices.start();
      final stored = await SharedPreferencesAsync().getString(
        themePreferenceKey,
      );
      return (services, themeModeFromPreference(stored));
    } catch (error, stack) {
      if (kDebugMode) debugPrint('Neighborly startup: $error\n$stack');
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: startup,
      builder: (context, snapshot) {
        final configuration = snapshot.data;
        if (configuration != null) {
          return ProviderScope(
            overrides: [
              firebaseServicesProvider.overrideWithValue(configuration.$1),
              initialThemeModeProvider.overrideWithValue(configuration.$2),
            ],
            child: NeighborlyApp(registerNativePush: nativePushSupported),
          );
        }
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          home: Scaffold(
            body: snapshot.hasError
                ? ErrorState(
                    title: 'Neighborly could not start',
                    message: snapshot.error is UnsupportedError
                        ? 'Connect this build to Firebase or launch it with the local emulator configuration.'
                        : 'Check your connection and Firebase settings, then try again.',
                    onRetry: () => setState(() => startup = _start()),
                  )
                : const LoadingView(message: 'Opening Neighborly…'),
          ),
        );
      },
    );
  }
}
