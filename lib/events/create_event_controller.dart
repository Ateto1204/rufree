import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/user_friendly_error.dart';
import 'event_repository.dart';

final createEventControllerProvider =
    AutoDisposeAsyncNotifierProvider<CreateEventController, void>(
  CreateEventController.new,
);

class CreateEventController extends AutoDisposeAsyncNotifier<void> {
  @override
  void build() {}

  Future<void> createEvent({
    required String groupId,
    required String uid,
    required String name,
    required DateTime start,
    required DateTime end,
  }) async {
    final trimmedName = name.trim();
    final validationError = _validateEvent(
      name: trimmedName,
      groupId: groupId,
      uid: uid,
      start: start,
      end: end,
    );
    if (validationError != null) {
      state = AsyncError(UserFacingException(validationError), StackTrace.current);
      return;
    }

    state = const AsyncLoading();

    try {
      await ref.read(eventRepositoryProvider).createEvent(
            groupId: groupId,
            uid: uid,
            name: trimmedName,
            start: start,
            end: end,
          );
      state = const AsyncData(null);
    } on FirebaseException catch (e, st) {
      state = AsyncError(UserFacingException(userFriendlyErrorMessage(e)), st);
    } catch (e, st) {
      state = AsyncError(UserFacingException(userFriendlyErrorMessage(e)), st);
    }
  }
}

String? _validateEvent({
  required String groupId,
  required String uid,
  required String name,
  required DateTime start,
  required DateTime end,
}) {
  if (uid.trim().isEmpty) return 'You must be signed in to create an event.';
  if (groupId.trim().isEmpty) return 'Missing group id.';

  if (name.isEmpty) return 'Event name is required.';
  if (name.length > 60) return 'Event name must be 60 characters or less.';

  if (end.isBefore(start)) return 'Start must be before or equal to end.';
  return null;
}

