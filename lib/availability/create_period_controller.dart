import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/user_friendly_error.dart';
import 'period_repository.dart';
import 'week_utils.dart';

final createPeriodControllerProvider =
    AutoDisposeAsyncNotifierProvider<CreatePeriodController, void>(
  CreatePeriodController.new,
);

class CreatePeriodController extends AutoDisposeAsyncNotifier<void> {
  @override
  void build() {}

  Future<void> createPeriod({
    required String groupId,
    required String eventId,
    required String uid,
    required String location,
    required DateTime periodStart,
    required DateTime periodEnd,
    required DateTime eventStart,
    required DateTime eventEnd,
  }) async {
    final trimmedLocation = location.trim();
    final validationError = _validatePeriod(
      groupId: groupId,
      eventId: eventId,
      uid: uid,
      location: trimmedLocation,
      start: periodStart,
      end: periodEnd,
      eventStart: eventStart,
      eventEnd: eventEnd,
    );
    if (validationError != null) {
      state = AsyncError(UserFacingException(validationError), StackTrace.current);
      return;
    }

    state = const AsyncLoading();

    try {
      final dayKey = dayKeyFromLocalDate(periodStart);

      // Optional client-side overlap check (best-effort). This is NOT race-safe;
      // concurrent writes from multiple devices can still create overlaps.
      final hasOverlap = await ref
          .read(periodRepositoryProvider)
          .hasOverlappingPeriodForUserOnDay(
            groupId: groupId,
            eventId: eventId,
            uid: uid,
            dayKey: dayKey,
            start: periodStart,
            end: periodEnd,
          );
      if (hasOverlap) {
        state = AsyncError(
          const UserFacingException(
            'This availability overlaps one of your existing periods.',
          ),
          StackTrace.current,
        );
        return;
      }

      await ref.read(periodRepositoryProvider).createPeriod(
            groupId: groupId,
            eventId: eventId,
            uid: uid,
            location: trimmedLocation,
            start: periodStart,
            end: periodEnd,
          );
      state = const AsyncData(null);
    } on FirebaseException catch (e, st) {
      state = AsyncError(UserFacingException(userFriendlyErrorMessage(e)), st);
    } catch (e, st) {
      state = AsyncError(UserFacingException(userFriendlyErrorMessage(e)), st);
    }
  }
}

String? _validatePeriod({
  required String groupId,
  required String eventId,
  required String uid,
  required String location,
  required DateTime start,
  required DateTime end,
  required DateTime eventStart,
  required DateTime eventEnd,
}) {
  if (uid.trim().isEmpty) return 'You must be signed in.';
  if (groupId.trim().isEmpty) return 'Missing group id.';
  if (eventId.trim().isEmpty) return 'Missing event id.';

  if (location.isEmpty) return 'Location is required.';
  if (location.length > 60) return 'Location must be 60 characters or less.';

  if (end.isBefore(start)) return 'Start must be before or equal to end.';
  if (!isSameLocalCalendarDate(start, end)) {
    return 'Start and end must be on the same day.';
  }

  if (start.isBefore(eventStart)) return 'Start must be within the event duration.';
  if (end.isAfter(eventEnd)) return 'End must be within the event duration.';

  return null;
}
