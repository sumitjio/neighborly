import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/firebase/firebase_services.dart';
import '../../../../core/firebase/push_registration.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/notification_source.dart';

final notificationSourceProvider = Provider<NotificationSource>(
  (ref) => NotificationSource(ref.watch(firebaseServicesProvider).firestore),
);

final notificationsProvider =
    StreamProvider.autoDispose<List<NeighborNotification>>((ref) {
      final uid = ref.watch(accountProvider).value?.uid;
      return uid == null
          ? Stream.value(const [])
          : ref.watch(notificationSourceProvider).watch(uid);
    });

final unreadNotificationsProvider = Provider.autoDispose<bool>((ref) {
  return ref.watch(notificationsProvider).value?.any((item) => !item.read) ??
      false;
});

final pushEventsProvider = StreamProvider.autoDispose<RemoteMessage>((
  ref,
) async* {
  if (!nativePushSupported) return;
  final initial = await FirebaseMessaging.instance.getInitialMessage();
  if (initial != null) yield initial;
  yield* FirebaseMessaging.onMessageOpenedApp;
});

final nativePushSyncProvider = Provider<void>((ref) {
  if (!nativePushSupported) return;
  final services = ref.watch(firebaseServicesProvider);
  ref.listen(accountProvider.select((account) => account.value?.uid), (_, uid) {
    if (uid != null) refreshPushRegistration(services, uid);
  }, fireImmediately: true);
  final refresh = FirebaseMessaging.instance.onRegistered.listen((
    installationId,
  ) {
    final uid = ref.read(accountProvider).value?.uid;
    if (uid != null) {
      refreshPushRegistration(services, uid, installationId: installationId);
    }
  });
  ref.onDispose(refresh.cancel);
});
