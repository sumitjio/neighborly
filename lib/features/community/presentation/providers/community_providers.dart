import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/firebase/firebase_services.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/datasources/firebase_community_source.dart';
import '../../data/repositories/firebase_community_repository.dart';
import '../../domain/entities/community.dart';
import '../../domain/repositories/community_repository.dart';

final communityRepositoryProvider = Provider<CommunityRepository>((ref) {
  final db = ref.watch(firebaseServicesProvider).firestore;
  return FirebaseCommunityRepository(FirebaseCommunitySource(db));
});

final discoverCommunitiesProvider = StreamProvider.autoDispose
    .family<List<Community>, String>(
      (ref, area) => ref.watch(communityRepositoryProvider).discover(area),
    );
final communityProvider = StreamProvider.autoDispose.family<Community?, String>(
  (ref, id) => ref.watch(communityRepositoryProvider).watch(id),
);
final myMembershipsProvider = StreamProvider.autoDispose<List<CommunityMember>>(
  (ref) {
    final uid = ref.watch(accountProvider).value?.uid;
    if (uid == null) return Stream.value(const []);
    return ref.watch(communityRepositoryProvider).memberships(uid);
  },
);
final communityMembersProvider = StreamProvider.autoDispose
    .family<List<CommunityMember>, String>(
      (ref, id) => ref.watch(communityRepositoryProvider).members(id),
    );
final membershipRequestProvider = StreamProvider.autoDispose
    .family<MembershipRequest?, String>((ref, id) {
      final uid = ref.watch(accountProvider).value?.uid;
      if (uid == null) return Stream.value(null);
      return ref.watch(communityRepositoryProvider).request(id, uid);
    });
final pendingMembershipsProvider = StreamProvider.autoDispose
    .family<List<MembershipRequest>, String>(
      (ref, id) => ref.watch(communityRepositoryProvider).pending(id),
    );

final activeCommunityIdProvider =
    AsyncNotifierProvider<ActiveCommunityController, String?>(
      ActiveCommunityController.new,
    );

final activeMembershipProvider = Provider<CommunityMember?>((ref) {
  final id = ref.watch(activeCommunityIdProvider).value;
  final memberships = ref.watch(myMembershipsProvider).value;
  if (memberships == null || memberships.isEmpty) return null;
  return memberships.where((member) => member.communityId == id).firstOrNull ??
      memberships.first;
});

class ActiveCommunityController extends AsyncNotifier<String?> {
  @override
  Future<String?> build() async {
    final uid = ref.watch(accountProvider.select((value) => value.value?.uid));
    return uid == null
        ? null
        : SharedPreferencesAsync().getString('activeCommunity.$uid');
  }

  Future<void> select(String communityId) async {
    final uid = ref.read(accountProvider).value?.uid;
    if (uid == null) return;
    await SharedPreferencesAsync().setString(
      'activeCommunity.$uid',
      communityId,
    );
    if (ref.mounted && ref.read(accountProvider).value?.uid == uid) {
      state = AsyncData(communityId);
    }
  }
}
