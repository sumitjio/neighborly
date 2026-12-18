import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/widgets/app_widgets.dart';
import '../features/auth/presentation/providers/auth_providers.dart';
import '../features/auth/presentation/screens/auth_screen.dart';
import '../features/auth/presentation/screens/verify_screen.dart';
import '../features/community/presentation/screens/community_screen.dart';
import '../features/community/presentation/screens/create_community_screen.dart';
import '../features/community/presentation/screens/explore_communities_screen.dart';
import '../features/feed/presentation/screens/compose_post_screen.dart';
import '../features/feed/presentation/screens/post_screen.dart';
import '../features/messaging/presentation/screens/blocked_neighbors_screen.dart';
import '../features/messaging/presentation/screens/chat_screen.dart';
import '../features/messaging/presentation/screens/messages_screen.dart';
import '../features/notifications/presentation/screens/notifications_screen.dart';
import '../features/profile/presentation/providers/profile_providers.dart';
import '../features/profile/presentation/screens/edit_profile_screen.dart';
import '../features/profile/presentation/screens/profile_activity_screen.dart';
import '../features/profile/presentation/screens/profile_privacy_screen.dart';
import '../features/profile/presentation/screens/profile_screen.dart';
import '../features/resources/domain/entities/neighbor_listing.dart';
import '../features/resources/presentation/screens/create_listing_screen.dart';
import '../features/resources/presentation/screens/listing_screen.dart';
import '../features/resources/presentation/screens/resources_screen.dart';
import 'neighborhood_shell.dart';

enum _Session { loading, error, signedOut, unverified, needsProfile, ready }

final _sessionProvider = Provider<_Session>((ref) {
  final auth = ref.watch(accountProvider);
  if (auth.hasError) return _Session.error;
  if (!auth.hasValue) return _Session.loading;
  final account = auth.value;
  if (account == null) return _Session.signedOut;
  if (!account.verified) return _Session.unverified;

  final profile = ref.watch(profileProvider(account.uid));
  if (profile.hasError) return _Session.error;
  if (!profile.hasValue) return _Session.loading;
  return profile.value == null ? _Session.needsProfile : _Session.ready;
});

const _authPaths = {'/sign-in', '/register', '/reset-password'};
const _gatePaths = {
  '/loading',
  '/connection',
  '/verify-email',
  '/setup-profile',
};

Uri? _requestedRoute(GoRouterState state) {
  final from = state.uri.queryParameters['from'];
  if (from != null) {
    final uri = Uri.tryParse(from);
    if (uri != null &&
        !uri.hasScheme &&
        !uri.hasAuthority &&
        uri.path.startsWith('/') &&
        !_gatePaths.contains(uri.path)) {
      return uri;
    }
  }
  return _gatePaths.contains(state.matchedLocation) ? null : state.uri;
}

String _gate(String path, Uri? destination) {
  if (destination == null || destination.toString() == '/') return path;
  return Uri(
    path: path,
    queryParameters: {'from': destination.toString()},
  ).toString();
}

ListingKind? _listingKind(GoRouterState state) => ListingKind.values
    .where((kind) => kind.name == state.pathParameters['kind'])
    .firstOrNull;

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(ref.read(_sessionProvider));
  ref.listen(_sessionProvider, (_, next) => refresh.value = next);
  final router = GoRouter(
    refreshListenable: refresh,
    redirect: (_, state) {
      final path = state.matchedLocation;
      final destination = _requestedRoute(state);
      final requestedAuth = _authPaths.contains(destination?.path);
      final redirect = switch (refresh.value) {
        _Session.loading => _gate('/loading', destination),
        _Session.error => _gate('/connection', destination),
        _Session.signedOut =>
          _authPaths.contains(path)
              ? null
              : requestedAuth
              ? destination.toString()
              : _gate('/sign-in', destination),
        _Session.unverified => _gate(
          '/verify-email',
          requestedAuth ? null : destination,
        ),
        _Session.needsProfile => _gate(
          '/setup-profile',
          requestedAuth ? null : destination,
        ),
        _Session.ready =>
          _gatePaths.contains(path) || _authPaths.contains(path)
              ? (requestedAuth ? null : destination)?.toString() ?? '/'
              : null,
      };
      return redirect == state.uri.toString() ? null : redirect;
    },
    errorBuilder: (context, state) => Scaffold(
      body: ErrorState(
        title: 'Page unavailable',
        message: 'Return home to continue.',
        onRetry: () => context.go('/'),
      ),
    ),
    routes: [
      GoRoute(
        path: '/loading',
        builder: (_, _) =>
            const Scaffold(body: LoadingView(message: 'Opening Neighborly…')),
      ),
      GoRoute(
        path: '/connection',
        builder: (_, _) => const _ConnectionScreen(),
      ),
      GoRoute(
        path: '/sign-in',
        builder: (_, _) => const AuthScreen(AuthForm.signIn),
      ),
      GoRoute(
        path: '/register',
        builder: (_, state) =>
            AuthScreen(AuthForm.register, initialEmail: state.extra as String?),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (_, state) =>
            AuthScreen(AuthForm.reset, initialEmail: state.extra as String?),
      ),
      GoRoute(path: '/verify-email', builder: (_, _) => const VerifyScreen()),
      GoRoute(
        path: '/setup-profile',
        builder: (_, _) => const EditProfileScreen(setup: true),
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, _) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/blocked',
        builder: (_, _) => const BlockedNeighborsScreen(),
      ),
      GoRoute(
        path: '/privacy',
        builder: (_, _) => const ProfilePrivacyScreen(),
      ),
      GoRoute(
        path: '/activity',
        builder: (_, _) => const ProfileActivityScreen(),
      ),
      GoRoute(
        path: '/compose',
        builder: (_, state) => ComposePostScreen(
          announcement: state.uri.queryParameters['category'] == 'announcement',
        ),
      ),
      GoRoute(
        path: '/posts/:id',
        builder: (_, state) => PostScreen(
          key: ValueKey(state.pathParameters['id']),
          id: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/resources/:kind',
        redirect: (_, state) => _listingKind(state) == null ? '/explore' : null,
        builder: (_, state) => ResourcesScreen(
          key: ValueKey(state.pathParameters['kind']),
          kind: _listingKind(state)!,
        ),
        routes: [
          GoRoute(
            path: 'new',
            builder: (_, state) =>
                CreateListingScreen(kind: _listingKind(state)!),
          ),
          GoRoute(
            path: ':id',
            builder: (_, state) => ListingScreen(
              key: ValueKey(state.pathParameters['id']),
              listingKey: (
                kind: _listingKind(state)!,
                id: state.pathParameters['id']!,
              ),
            ),
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => NeighborhoodShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/', builder: (_, _) => const NeighborhoodHome()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/explore',
                builder: (_, state) {
                  final joined = state.uri.queryParameters['view'] == 'joined';
                  return ExploreCommunitiesScreen(
                    key: ValueKey(joined),
                    showJoined: joined,
                  );
                },
                routes: [
                  GoRoute(
                    path: 'create',
                    builder: (_, _) => const CreateCommunityScreen(),
                  ),
                  GoRoute(
                    path: ':id',
                    builder: (_, state) => CommunityScreen(
                      key: ValueKey(state.pathParameters['id']),
                      id: state.pathParameters['id']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/messages',
                builder: (_, _) => const MessagesScreen(),
                routes: [
                  GoRoute(
                    path: 'chat/:id',
                    builder: (_, state) => ChatScreen(
                      key: ValueKey(state.pathParameters['id']),
                      id: state.pathParameters['id']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, _) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'edit',
                    builder: (_, _) => const EditProfileScreen(setup: false),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});

class _ConnectionScreen extends ConsumerWidget {
  const _ConnectionScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(accountProvider).value;
    return Scaffold(
      body: ErrorState(
        title: 'Couldn’t open your account',
        message: 'Check your connection, then try again.',
        onRetry: () {
          if (account == null) {
            ref.invalidate(accountProvider);
          } else {
            ref.invalidate(profileProvider(account.uid));
          }
        },
        secondary: account == null
            ? null
            : TextButton(
                onPressed: () async {
                  try {
                    await ref.read(authRepositoryProvider).signOut();
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Couldn’t sign out. Try again.'),
                        ),
                      );
                    }
                  }
                },
                child: const Text('Sign out'),
              ),
      ),
    );
  }
}
