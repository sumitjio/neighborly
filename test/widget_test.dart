import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neighborly/app/neighborly_app.dart';
import 'package:neighborly/features/community/presentation/providers/community_providers.dart';
import 'package:neighborly/features/auth/domain/entities/account.dart';
import 'package:neighborly/features/auth/domain/repositories/auth_repository.dart';
import 'package:neighborly/features/auth/presentation/providers/auth_providers.dart';
import 'package:neighborly/features/profile/domain/entities/user_profile.dart';
import 'package:neighborly/features/profile/domain/repositories/profile_repository.dart';
import 'package:neighborly/features/profile/presentation/providers/profile_providers.dart';
import 'package:neighborly/features/notifications/data/notification_source.dart';
import 'package:neighborly/features/notifications/presentation/providers/notification_providers.dart';

void main() {
  testWidgets('mobile sign-in validates and opens registration', (
    tester,
  ) async {
    final auth = _TestAuth();
    addTearDown(auth.changes.close);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _open(tester, auth, _TestProfiles(null));
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    final create = find.text('Create an account');
    await tester.ensureVisible(create);
    await tester.tap(create);
    await tester.pumpAndSettle();
    expect(find.text('Join Neighborly'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('verification and profile gates protect the app shell', (
    tester,
  ) async {
    final auth = _TestAuth();
    final profiles = _TestProfiles(null);
    final notifications = StreamController<List<NeighborNotification>>();
    addTearDown(auth.changes.close);
    addTearDown(profiles.changes.close);
    addTearDown(notifications.close);
    await _open(tester, auth, profiles, notifications: notifications.stream);

    auth.changes.add(
      const Account(
        uid: 'neighbor',
        email: 'test@example.org',
        verified: false,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Verify your email'), findsOneWidget);

    auth.changes.add(
      const Account(uid: 'neighbor', email: 'test@example.org', verified: true),
    );
    await tester.pumpAndSettle();
    expect(find.text('Set up your profile'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Dana Hill');
    final finish = find.text('Finish setup');
    await tester.ensureVisible(finish);
    await tester.tap(finish);
    await tester.pumpAndSettle();
    expect(find.text('Hi, Dana.'), findsOneWidget);
    expect(profiles.savedName, 'Dana Hill');

    notifications.add(const [
      NeighborNotification(
        id: 'notice',
        kind: 'announcement',
        title: 'Park clean-up',
        body: 'Join your neighbors.',
        route: '/posts/notice',
        read: false,
      ),
    ]);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Notifications, unread activity'), findsOneWidget);

    notifications.add(const []);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Notifications'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Dana Hill'), findsOneWidget);

    final signOut = find.text('Sign out');
    await tester.scrollUntilVisible(
      signOut,
      180,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(signOut);
    await tester.pumpAndSettle();
    expect(find.text('Welcome home.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _open(
  WidgetTester tester,
  _TestAuth auth,
  _TestProfiles profiles, {
  Stream<List<NeighborNotification>>? notifications,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        myMembershipsProvider.overrideWith((ref) => Stream.value(const [])),
        notificationsProvider.overrideWith(
          (ref) => notifications ?? Stream.value(const []),
        ),
        profileRepositoryProvider.overrideWithValue(profiles),
      ],
      child: const NeighborlyApp(),
    ),
  );
  await tester.pumpAndSettle();
}

class _TestAuth implements AuthRepository {
  final changes = StreamController<Account?>.broadcast();

  @override
  Stream<Account?> watchAccount() async* {
    yield null;
    yield* changes.stream;
  }

  @override
  Future<void> signOut() async => changes.add(null);

  @override
  Future<void> register(String email, String password) async {}

  @override
  Future<void> signIn(String email, String password) async {}

  @override
  Future<void> signInWithGoogle() async {}

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> sendVerification() async {}

  @override
  Future<bool> refreshVerification() async => false;
}

class _TestProfiles implements ProfileRepository {
  _TestProfiles(this.initial);

  final UserProfile? initial;
  final changes = StreamController<UserProfile?>.broadcast();
  String? savedName;

  @override
  Future<Uint8List?> loadAvatar(String path) async => null;

  @override
  Stream<bool> watchCacheStatus(String uid) => Stream.value(false);

  @override
  Stream<bool> watchAllowNewChats(String uid) => Stream.value(true);

  @override
  Future<void> setAllowNewChats(String uid, bool allowed) async {}

  @override
  Stream<UserProfile?> watch(String uid) async* {
    yield initial;
    yield* changes.stream;
  }

  @override
  Future<void> save({
    required String uid,
    required String displayName,
    required String bio,
    Uint8List? avatar,
    bool removeAvatar = false,
  }) async {
    savedName = displayName;
    changes.add(UserProfile(uid: uid, displayName: displayName, bio: bio));
  }
}
