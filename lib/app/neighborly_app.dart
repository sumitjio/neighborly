import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../features/notifications/presentation/providers/notification_providers.dart';
import 'router.dart';

class NeighborlyApp extends ConsumerWidget {
  const NeighborlyApp({super.key, this.registerNativePush = false});

  final bool registerNativePush;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    if (registerNativePush) {
      ref.watch(nativePushSyncProvider);
      ref.listen(pushEventsProvider, (_, event) {
        if (event.value != null) router.push('/notifications');
      });
    }
    return MaterialApp.router(
      title: 'Neighborly',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      routerConfig: router,
    );
  }
}
