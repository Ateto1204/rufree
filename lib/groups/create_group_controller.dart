import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/user_friendly_error.dart';
import 'group_repository.dart';

final createGroupControllerProvider =
    AutoDisposeAsyncNotifierProvider<CreateGroupController, void>(
      CreateGroupController.new,
    );

class CreateGroupController extends AutoDisposeAsyncNotifier<void> {
  @override
  void build() {}

  Future<void> createGroup({required String name, required String uid}) async {
    final trimmedName = name.trim();
    final validationError = _validateGroupName(trimmedName);
    if (validationError != null) {
      state = AsyncError(
        UserFacingException(validationError),
        StackTrace.current,
      );
      return;
    }

    if (uid.trim().isEmpty) {
      state = AsyncError(
        const UserFacingException('You must be signed in to create a group.'),
        StackTrace.current,
      );
      return;
    }

    state = const AsyncLoading();

    try {
      await ref
          .read(groupRepositoryProvider)
          .createGroup(name: trimmedName, uid: uid);
      state = const AsyncData(null);
    } on FirebaseException catch (e, st) {
      state = AsyncError(
        UserFacingException(userFriendlyErrorMessage(e, "A1")),
        st,
      );
    } catch (e, st) {
      state = AsyncError(
        UserFacingException(userFriendlyErrorMessage(e, "A2")),
        st,
      );
    }
  }
}

String? _validateGroupName(String name) {
  if (name.isEmpty) return 'Group name is required.';
  if (name.length > 40) return 'Group name must be 40 characters or less.';
  return null;
}
