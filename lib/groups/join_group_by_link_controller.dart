import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/user_friendly_error.dart';
import 'group_repository.dart';

final joinGroupByLinkControllerProvider =
    AutoDisposeAsyncNotifierProvider<JoinGroupByLinkController, void>(
      JoinGroupByLinkController.new,
    );

class JoinGroupByLinkController extends AutoDisposeAsyncNotifier<void> {
  @override
  void build() {}

  Future<String?> joinGroupByLink({
    required String link,
    required String uid,
  }) async {
    final trimmedLink = link.trim();
    if (trimmedLink.isEmpty) {
      state = AsyncError(
        const UserFacingException('Paste an invitation link first.'),
        StackTrace.current,
      );
      return null;
    }

    if (uid.trim().isEmpty) {
      state = AsyncError(
        const UserFacingException('You must be signed in to join a group.'),
        StackTrace.current,
      );
      return null;
    }

    state = const AsyncLoading();

    try {
      final result = await ref
          .read(groupRepositoryProvider)
          .joinGroupByLink(link: trimmedLink, uid: uid);
      state = const AsyncData(null);
      return result.alreadyMember ? 'Already a member' : 'Joined group';
    } on FirebaseException catch (error, stackTrace) {
      state = AsyncError(
        UserFacingException(userFriendlyErrorMessage(error)),
        stackTrace,
      );
      return null;
    } catch (error, stackTrace) {
      state = AsyncError(
        UserFacingException(userFriendlyErrorMessage(error)),
        stackTrace,
      );
      return null;
    }
  }
}
