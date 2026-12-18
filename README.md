# Neighborly

**A full-stack Flutter community platform that helps neighbors connect, share resources and look out for one another.**

![Flutter](https://img.shields.io/badge/Flutter-3.47.8-02569B) ![Firebase](https://img.shields.io/badge/Backend-Firebase-FFCA28) ![TypeScript](https://img.shields.io/badge/Functions-TypeScript-3178C6) [![Verify Neighborly](https://github.com/sumitjio/bitly_clone/actions/workflows/verify.yml/badge.svg)](https://github.com/sumitjio/bitly_clone/actions/workflows/verify.yml)

Neighborly includes a responsive Flutter app for Android, iOS and web as well as a separate [Flutter web administration dashboard](admin/README.md). A reproducible, seeded Firebase Emulator Suite demo lets reviewers explore the app without a cloud project or billing account.

<table>
  <tr>
    <td width="30%"><img src="docs/screenshots/member-sign-in.png" alt="Neighborly mobile sign-in" width="300"></td>
    <td><img src="docs/screenshots/admin-overview.png" alt="Neighborly administration dashboard" width="700"></td>
  </tr>
  <tr><td>Member sign-in</td><td>Administration dashboard</td></tr>
</table>

Screenshots from the local Firebase emulator environment.

## Try the portfolio demo

From the repository root, install dependencies and start the real local Firebase services.

```powershell
flutter pub get
npm --prefix functions ci
npm --prefix functions run build
firebase emulators:start --project demo-neighborly --only auth,firestore,storage,functions
```

With the emulators running, populate a neighborhood from another terminal and launch the member client.

```powershell
node scripts/seed_demo.mjs
flutter run -d chrome --web-port=7357 --dart-define-from-file=config/emulator.json
```

Choose **Try the local demo** on the sign-in screen. To explore the administration dashboard, open another terminal.

```powershell
cd admin
flutter pub get
flutter run -d chrome --web-port=7362 --dart-define-from-file=config/emulator.json
```

Choose **Try the local admin demo**. The two demo buttons use actual Firebase email authentication and are available in emulator builds. For manual sign-in, use the following public, local fixture accounts with the password `neighborly-demo-only`.

| Account | Explore |
| --- | --- |
| `maya@example.test` | Member and Riverside Neighbors owner, feed, notifications, chat |
| `arjun@example.test` | Lending, posts and another side of the same conversation |
| `leena@example.test` | Service listing and approval-based Garden Club owner |
| `admin@example.test` | Dashboard, user management, moderation and audit log |

The seed script targets loopback emulators and preserves edits when run again in the same emulator session. Try liking an announcement, replying privately from a second browser session, borrowing a drill, or reviewing the pending report in the admin dashboard. Each operation uses the app's Firebase data layer.

## Architecture

```mermaid
flowchart LR
    A[Flutter member app] --> B[Riverpod and GoRouter]
    B --> C[Feature repositories]
    C --> D[Firebase Auth]
    C --> E[Cloud Firestore]
    C --> F[Cloud Storage]
    E --> G[TypeScript Cloud Functions]
    G --> H[Firebase Cloud Messaging]
    G --> E
    I[Flutter admin dashboard] --> G
    I --> D
```

- **Client architecture** uses feature-first layers, typed domain entities, Riverpod, GoRouter, Freezed, responsive Material UI and persistent system/light/dark preferences.
- **Firebase backend** uses Auth, Firestore transactions and realtime streams, Storage image compression, notification triggers, and administrator-only callables with audit logging.
- **Engineering and quality** includes Firestore and Storage security rules, composite indexes, Flutter widget and image tests, TypeScript unit tests, emulator integration suites and a GitHub Actions verification workflow.

## Project status

The local emulator demo is intended for development, testing and portfolio review. See [TODO.md](TODO.md) for the remaining production configuration, native device validation and security hardening. A live Firebase project and platform signing are still required for a public release.

## Features

Phase 1 includes Firebase email registration and sign-in, Google sign-in integration, verification email, password reset, persistent sessions, profile setup and editing, private avatar uploads, and system/light/dark themes. The navigation shell includes Home, Explore, Create, Messages, and Profile. Phase 2 adds community discovery by city or area, joining, owner and admin approval, private member lists, and active community switching. Phase 3 adds the realtime feed, photo posts, likes, comments, replies, reporting, and authorized deletion.

Phase 4 adds help requests and offers, lending and return dates, local services and reviews, and searchable lost-and-found listings. Phase 5 adds private messages with photos, read receipts, unread counts, blocking, reports, and in-app notifications. Members can contact service providers and lost-and-found posters from listings.

Phase 6 adds administration metrics, account suspension and reinstatement, community edits, post moderation, report review, and an audit log. Phase 7 adds native Firestore persistence, cached-data feedback, profile activity, private conversation preferences, and release configuration.

## Run locally

Install Flutter with Dart 3.13.7 or newer, Node.js 22, the Firebase CLI, and a JDK supported by the Firestore emulator. Flutter 3.47.8 and Firebase CLI 15.7.0 were used in this workspace.

```powershell
flutter pub get
npm --prefix functions ci
npm --prefix functions run build
firebase emulators:start --project demo-neighborly --only auth,firestore,storage,functions
```

Run the member app from another terminal.

```powershell
flutter run -d chrome --web-port=7357 --dart-define-from-file=config/emulator.json
flutter devices
flutter run -d <device-id> --dart-define-from-file=config/emulator.json
```

Choose either target. Use the [Emulator UI](http://127.0.0.1:4000) to inspect Auth accounts, Firestore documents, and Storage objects. After sending an email verification or reset link inside the app, open the action URL printed in the emulator terminal. Then select **Check verification** in the app. The emulator uses local test accounts.

The app uses loopback from Chrome and iOS Simulator and `10.0.2.2` from the Android emulator. For a physical device, configure the emulator to listen on an address reachable from that device on your development network and pass `--dart-define=FIREBASE_EMULATOR_HOST=<host>`. Emulator HTTP is enabled for Android debug and profile builds.

## Connect a live Firebase project

1. Create or select a Firebase project in the console. Provision Firestore and a Cloud Storage bucket. Enable Email/Password and Google under Authentication. Set an email password policy consistent with the app, which requires at least eight characters.
2. Sign in to the CLI and use FlutterFire to generate `lib/firebase_options.dart` for your real project. The source checkout contains a configuration stub so emulator mode can build independently.

   ```powershell
   firebase login
   dart pub global activate flutterfire_cli
   flutterfire configure --project <project-id> --platforms android,ios,web
   firebase deploy --project <project-id> --only 'firestore:rules,firestore:indexes,storage'
   ```

   Review existing application rules before deploying to a shared Firebase project. The project rules in this checkout cover the data models implemented here.

3. For Android Google sign-in, register the SHA-1 and SHA-256 certificates for each build you distribute and refresh the native configuration. For iOS, add the reversed iOS client ID as a Runner URL scheme and add the iOS Google client configuration. Set the web OAuth client ID in `config/production.json` if Android cannot discover it from the native configuration. Add your deployed web host to the Firebase Auth authorized domains. [Flutter Firebase setup](https://firebase.google.com/docs/flutter/setup) · [Google sign-in setup](https://firebase.google.com/docs/auth/flutter/federated-auth)
4. Copy `config/production.example.json` to `config/production.json`. To activate App Check, register Android Play Integrity and iOS App Attest with DeviceCheck fallback, register a reCAPTCHA v3 site key for web if used, and set `FIREBASE_APP_CHECK` to `true`. For local debug builds against a live project, register a debug token in Firebase and pass `--dart-define=FIREBASE_APP_CHECK_DEBUG=true` as needed. Check request metrics before enabling enforcement. [App Check setup](https://firebase.google.com/docs/app-check/flutter/default-providers)
5. FlutterFire configures the supported native Crashlytics build integration. Run its setup again whenever adding a platform and verify reports and symbols against a staging project before release. The app registers Flutter and platform error handlers in native release builds.
6. Enable Firebase Cloud Messaging in the project. For iOS, upload an APNs key, enable Push Notifications and the Remote notifications background mode in Xcode, and use a signed device build. Open **Notifications** in the app to enable native push. The browser member app supports the in-app notification list. Configure the Functions region for your Firestore location before deployment. [Flutter FCM setup](https://firebase.google.com/docs/cloud-messaging/flutter/get-started) · [Firebase Functions setup](https://firebase.google.com/docs/functions/get-started)

```powershell
npm --prefix functions ci
npm --prefix functions test
firebase deploy --project <project-id> --only functions
```

```powershell
Copy-Item config/production.example.json config/production.json
flutter run --dart-define-from-file=config/production.json
flutter build appbundle --dart-define-from-file=config/production.json
# Requires macOS, Xcode, and signing
flutter build ipa --dart-define-from-file=config/production.json
```

Copy `android/key.properties.example` to `android/key.properties` and fill in the values for your upload keystore before building a release. The signing properties file is ignored by Git. Keep signing keys, OAuth client secrets, debug attestation tokens, and service account credentials outside the repository. [Flutter Android release signing](https://docs.flutter.dev/deployment/android)

The hosting targets use the member and admin build directories. Register the two site IDs in your Firebase project and build the admin web app using [its setup instructions](admin/README.md) before deploying.

```powershell
flutter build web --dart-define-from-file=config/production.json
firebase target:apply hosting member <member-site-id> --project <project-id>
firebase target:apply hosting admin <admin-site-id> --project <project-id>
firebase deploy --project <project-id> --only 'hosting:member,hosting:admin'
```

## Verify changes

```powershell
dart run build_runner build
dart format lib test
flutter analyze
flutter test
npm --prefix functions test
firebase emulators:exec --project demo-neighborly --only auth,firestore,storage,functions "node scripts/verify_emulators.mjs"
```

With the four emulators running, run `node scripts/verify_emulators.mjs` directly. It covers authentication, member data, lending, private messaging, notification triggers, and privileged moderation. Run `node scripts/test_demo_emulators.mjs` to verify the repeatable seeded portfolio flow. Run `flutter analyze` and `flutter test` from `admin/` to verify the separate Flutter project. The GitHub Actions workflow also checks both web builds.

## Data and architecture

`users/{uid}` stores a display name, biography, optional Storage object path, and Firestore-managed creation and update timestamps. The Firebase Auth UID identifies the account. The app keeps the account email in Firebase Auth. Rules limit profile and avatar access to the verified owner and reject arbitrary profile fields. Profile updates use a Firestore transaction so they preserve the creation time and a text edit retains the latest avatar. Replaced photos have unique object paths. Privileged cleanup for unreferenced uploads is tracked in [TODO.md](TODO.md).

`communities/{communityId}` stores discoverable directory information and an immutable owner ID and membership policy. The directory uses an exact, normalized area match and requires no location permission. `communities/{communityId}/members/{uid}` stores the role and a display-name snapshot to avoid making private profile documents readable to other members. The snapshot reflects the name at the time of joining or requesting access. `community_membership_requests/{communityId}_{uid}` enforces one request per applicant and community. Firestore rules validate that owner membership is created with the community and that an approval and its membership are written in one transaction. Only community owners can promote or demote admins.

`posts/{postId}` stores a community ID, author snapshot, category, text, optional Storage path, and server timestamp. Likes use one document per account under `posts/{postId}/likes`. The count and like document change in the same transaction. Comments use a nullable parent ID for one level of replies. The feed opens with 20 posts and loads older entries 20 at a time, up to 100. `reports/{reportId}` deduplicates reports from the same account on the same post. Storage rules verify community membership and the exact image path on the post. Deletion revokes access to the discussion and photo. Orphan cleanup is tracked in [TODO.md](TODO.md).

Help requests keep offers under `help_requests/{id}/offers`. `item_borrow_requests` uses one document per listing and borrower. Accepting an offer or request, completing a loan, and changing a return date update the two affected documents atomically. Reviews use one document per reviewer under a service provider profile. Lost-and-found search matches a normalized title prefix. Listing media is readable when the listing references the exact object.

`chats/{chatId}` stores two participants, inbox previews, unread counts, and each participant’s last read time. A message under `chats/{chatId}/messages` commits with the preview and recipient count. Either participant can block future messages. Chat media follows participant access. `notifications/{notificationId}` is written by Functions and read by its recipient. Deterministic IDs deduplicate deliveries, and native push previews use generic text. Functions materialize notifications in the emulator. Native FCM delivery requires a live project and device registration.

Firestore rules enforce the recipient’s privacy preference when someone starts a conversation. Android and iOS builds connected to a live project persist Firestore reads on the device. The app shows when it is displaying cached data. Transactions still require a server connection.

Admin callables verify App Check in live deployments and validate the caller’s current administrator claim against Firebase Authentication. Suspensions immediately deny Firestore access and Storage uploads. Reads of community and chat media use the two Storage rule lookups to check membership and the published object path. A previously issued ID token can still authorize a read of a known media path until it expires. [Cloud Storage rule lookup limits](https://firebase.google.com/docs/storage/security/rules-conditions)

Features separate Firebase data access, domain contracts, and Riverpod-backed UI. The GoRouter shell protects member routes until the account is verified and the initial profile is present. The architecture follows Deliverzler’s feature layering and reactive navigation patterns. AppFlowy and FluffyChat were reviewed as references for adapting UI to larger screens and separating messaging concerns. FlutterFire and official Firebase documentation inform the backend integration. [Deliverzler](https://github.com/AhmedLSayed9/deliverzler) · [AppFlowy](https://github.com/AppFlowy-IO/AppFlowy) · [FluffyChat](https://github.com/krille-chan/fluffychat) · [FlutterFire](https://github.com/firebase/flutterfire) · [Awesome Flutter](https://github.com/Solido/awesome-flutter)

## Artwork

The built-in image generation tool created `assets/neighbors.webp` using this prompt.

> Use case photorealistic-natural. Asset for Neighborly, a premium neighborhood mutual-aid Flutter app welcome screen. Portrait 2:3 editorial lifestyle photograph of two adult neighbors chatting and sharing a small crate of garden vegetables over the low gate of a tree-lined residential front garden. Warm, authentic candid interaction, varied ages and skin tones, leafy foreground, dusty-indigo accents, warm natural daylight, gentle film texture, magazine-quality restrained colors. Frame both people in the central upper half so a tight center crop also works. Dark foliage near the bottom for white headline overlay. No lettering, logos, frames, UI, or watermark.
