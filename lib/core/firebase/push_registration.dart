import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'firebase_services.dart';

const _devicePreference = 'push.device';
String _enabledPreference(String uid) => 'push.enabled.$uid';

bool get nativePushSupported =>
    !kIsWeb &&
    !useFirebaseEmulators &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

DocumentReference<Map<String, dynamic>> _device(
  FirebaseServices services,
  String uid,
  String device,
) => services.firestore
    .collection('users')
    .doc(uid)
    .collection('devices')
    .doc(device);

Future<bool> pushEnabled(String uid) async =>
    nativePushSupported &&
    await SharedPreferencesAsync().getBool(_enabledPreference(uid)) == true;

Future<void> _storeInstallation(
  FirebaseServices services,
  String uid,
  String installationId,
) async {
  if (!nativePushSupported || services.auth.currentUser?.uid != uid) return;
  final prefs = SharedPreferencesAsync();
  final stored = await prefs.getString(_devicePreference);
  final device = stored ?? const Uuid().v4();
  if (stored == null) await prefs.setString(_devicePreference, device);
  if (services.auth.currentUser?.uid != uid) return;
  await _device(services, uid, device).set({
    'installationId': installationId,
    'updatedAt': FieldValue.serverTimestamp(),
  });
}

Future<bool> enablePush(FirebaseServices services, String uid) async {
  if (!nativePushSupported) return false;
  final messaging = FirebaseMessaging.instance;
  final permission = await messaging.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );
  if (permission.authorizationStatus != AuthorizationStatus.authorized &&
      permission.authorizationStatus != AuthorizationStatus.provisional) {
    return false;
  }
  final registered = Completer<String>();
  final subscription = messaging.onRegistered.listen((installationId) {
    if (!registered.isCompleted) registered.complete(installationId);
  });
  try {
    await messaging.register();
    final installation = await registered.future.timeout(
      const Duration(seconds: 12),
    );
    if (services.auth.currentUser?.uid != uid) return false;
    await _storeInstallation(services, uid, installation);
    await SharedPreferencesAsync().setBool(_enabledPreference(uid), true);
    return true;
  } finally {
    await subscription.cancel();
  }
}

Future<void> detachPush(FirebaseServices services, String? uid) async {
  if (uid == null || !await pushEnabled(uid)) return;
  try {
    final device = await SharedPreferencesAsync().getString(_devicePreference);
    if (device != null) {
      await _device(
        services,
        uid,
        device,
      ).delete().timeout(const Duration(seconds: 3));
    }
  } catch (_) {
    // Unregistration is attempted independently when Firestore is offline.
  }
  try {
    await FirebaseMessaging.instance.unregister().timeout(
      const Duration(seconds: 3),
    );
  } catch (_) {
    // System notification payloads contain a generic prompt.
  }
}

Future<void> refreshPushRegistration(
  FirebaseServices services,
  String uid, {
  String? installationId,
}) async {
  if (!await pushEnabled(uid) || services.auth.currentUser?.uid != uid) return;
  try {
    if (installationId == null) {
      await FirebaseMessaging.instance.register();
    } else {
      await _storeInstallation(services, uid, installationId);
    }
  } catch (_) {
    if (kDebugMode) {
      debugPrint('Neighborly could not refresh push registration.');
    }
  }
}
