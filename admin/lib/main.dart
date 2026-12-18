import 'package:flutter/material.dart';

import 'admin_api.dart';
import 'admin_login.dart';
import 'admin_workspace.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NeighborlyAdmin());
}

class NeighborlyAdmin extends StatefulWidget {
  const NeighborlyAdmin({super.key});

  @override
  State<NeighborlyAdmin> createState() => _NeighborlyAdminState();
}

class _NeighborlyAdminState extends State<NeighborlyAdmin> {
  late Future<AdminApi> _startup = AdminApi.start();

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Neighborly Administration',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff4b46c1)),
      scaffoldBackgroundColor: const Color(0xfff6f7fb),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: Colors.white,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    home: FutureBuilder(
      future: _startup,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return AdminStateView(
            title: 'Administration could not start',
            message: 'Check Firebase and App Check configuration, or use the local emulator settings.',
            retry: () => setState(() => _startup = AdminApi.start()),
          );
        }
        if (snapshot.data case final api?) return AdminLoginGate(api: api);
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      },
    ),
  );
}
