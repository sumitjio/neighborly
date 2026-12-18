# Neighborly Administration

This separate Flutter web app uses Firebase Authentication and Cloud Functions. The server checks the administrator claim and the current Firebase Auth account before returning data or making changes.

Start Firebase Auth, Firestore, Storage, and Functions emulators from the member project root. Create and verify a development Auth account before granting the administrator claim.

```powershell
$env:FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9099'
node functions/scripts/admin-claim.cjs --project demo-neighborly --uid <uid>
Remove-Item Env:FIREBASE_AUTH_EMULATOR_HOST
Set-Location admin
flutter pub get
flutter run -d chrome --web-port=7362 --dart-define-from-file=config/emulator.json
```

For a hosted build, run FlutterFire in this directory to register a separate web app in the same Firebase project. Add the admin host to Auth authorized domains and configure reCAPTCHA v3 App Check for that web app. Grant administrator status through a trusted machine with Firebase Admin permissions, using `--live` to confirm a real project change. Sign in again after granting or revoking claims.

```powershell
flutterfire configure --project <project-id> --platforms web
Copy-Item config/production.example.json config/production.json
# Set FIREBASE_RECAPTCHA_SITE_KEY in config/production.json before building
flutter build web --dart-define-from-file=config/production.json
```

Deploy `build/web` to the admin site. The hosting origin, connection to the named live Firebase project, and Admin claim setup are external configuration steps. [Flutter Firebase setup](https://firebase.google.com/docs/flutter/setup) · [Flutter App Check](https://firebase.google.com/docs/app-check/flutter/default-providers)
