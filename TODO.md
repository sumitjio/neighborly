# Neighborly implementation progress

## Phase 1 — Foundation

- [x] Flutter Android, iOS, and member web scaffold.
- [x] Responsive theme, authentication screens, and protected navigation.
- [x] Firebase email and Google sign-in integration, verification, password reset, and sign-out.
- [x] Firestore profile setup and editing with private, compressed Storage avatars.
- [x] Emulator configuration, profile and avatar security rules, and test coverage.
- [ ] Connect the owner’s live Firebase project and validate Google OAuth, App Check, native Crashlytics, and native release signing on provisioned builds.
- [ ] Add trusted cleanup for replaced or abandoned avatar uploads.

## Phase 2 — Communities

- [x] Area-based discovery, open communities, and approval-based communities.
- [x] Membership requests, review, role management, private member lists, and switching.
- [x] Firestore authorization rules, indexes, and emulator tests.
- [ ] Add cursor paging beyond the current discovery, member-list, and queue limits.

## Phase 3 — Feed

- [x] Realtime feed, load more, and category filters.
- [x] Text and photo posts, likes, comments, replies, reporting, and authorized deletion.
- [x] Emulator coverage for community access and write validation.
- [ ] Add archive paging beyond the live feed window and paging for long discussions.
- [ ] Add privileged cleanup for deleted posts, their subcollections, and abandoned media.

## Phase 4 — Neighborhood resources

- [x] Help requests, offers, approvals, and completion.
- [x] Item listings, borrowing, return dates, and issue reports.
- [x] Service profiles and reviews, plus lost-and-found search and recovery.
- [x] Private resource and media access with emulator rule coverage.
- [x] Connect service and lost-and-found contact actions to private messaging.

## Phase 5 — Messaging and notifications

- [x] Private realtime chat, photo attachments, read receipts, unread counts, and conversation list.
- [x] Contact actions, blocking, reporting, and client rules tests.
- [x] In-app notification list, TypeScript notification triggers, and report queue hook.
- [x] Native FCM registration and push delivery code.
- [ ] Verify native FCM delivery with the owner’s Firebase project and app signing.

## Phase 6 — Administration

- [x] Separate web dashboard with server-verified administrator claims.
- [x] Metrics, paginated tables, account suspension, reinstatement, and community edits.
- [x] Post moderation, report review, and audit logs.

## Phase 7 — Offline behavior and release preparation

- [x] Native Firestore persistence and cached-data feedback.
- [x] Private conversation preferences and recent profile activity.
- [x] Android upload signing template and distinct web hosting targets.
- [x] Flutter analysis and tests, member and admin web builds, Android debug APK, and a passing run of all six Firebase emulator suites.
- [ ] Verify native offline behavior on devices and build the signed iOS app on macOS.
- [ ] Connect the live Firebase project, deploy rules, indexes, functions, and hosting, and verify production sign-in, attestation, crash reporting, and push delivery.
- [ ] Close the remaining Storage access window for suspended accounts with an unexpired ID token and a previously known media path.

## Portfolio demo

- [x] Repeatable local Firebase fixture with sample members, communities, a populated feed, resources, a chat and a report queue.
- [x] Emulator-only member and administrator demo sign-in actions.
- [x] Unread activity indicator in the member navigation.
- [x] Direct home shortcuts for help requests, lending, local services and lost-and-found.
- [x] Repository overview, screenshots and automated verification workflow.
- [ ] Configure and verify a live portfolio deployment after selecting a Firebase project.
