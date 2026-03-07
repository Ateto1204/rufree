import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/user_friendly_error.dart';
import 'period.dart';
import 'period_repository.dart';
import 'time_slot_availability.dart';

final hourBlockToggleControllerProvider =
    NotifierProvider.autoDispose<
      HourBlockToggleController,
      HourBlockToggleState
    >(HourBlockToggleController.new);

class HourBlockToggleState {
  const HourBlockToggleState({
    this.optimisticAvailabilityByBlockId = const <String, bool>{},
    this.pendingBlockIds = const <String>{},
  });

  final Map<String, bool> optimisticAvailabilityByBlockId;
  final Set<String> pendingBlockIds;

  HourBlockToggleState copyWith({
    Map<String, bool>? optimisticAvailabilityByBlockId,
    Set<String>? pendingBlockIds,
  }) {
    return HourBlockToggleState(
      optimisticAvailabilityByBlockId:
          optimisticAvailabilityByBlockId ??
          this.optimisticAvailabilityByBlockId,
      pendingBlockIds: pendingBlockIds ?? this.pendingBlockIds,
    );
  }
}

class HourBlockToggleController
    extends AutoDisposeNotifier<HourBlockToggleState> {
  @override
  HourBlockToggleState build() => const HourBlockToggleState();

  Future<String?> toggleHourBlockAvailability({
    required String groupId,
    required String eventId,
    required String uid,
    required HourBlockAvailability block,
    required DateTime eventStart,
    required DateTime eventEnd,
  }) async {
    final blockId = block.currentUserBlockId;
    if (uid.trim().isEmpty || blockId == null) {
      return 'You must be signed in.';
    }
    if (state.pendingBlockIds.contains(blockId)) {
      return null;
    }

    if (block.hasCurrentUserLegacyAvailability) {
      return 'This block was created with the older custom-time flow and can’t be edited from the grid.';
    }

    final desiredAvailability =
        !(state.optimisticAvailabilityByBlockId[blockId] ??
            block.isCurrentUserAvailable);

    state = state.copyWith(
      optimisticAvailabilityByBlockId: <String, bool>{
        ...state.optimisticAvailabilityByBlockId,
        blockId: desiredAvailability,
      },
      pendingBlockIds: <String>{...state.pendingBlockIds, blockId},
    );

    try {
      await ref
          .read(periodRepositoryProvider)
          .toggleHourBlockAvailability(
            groupId: groupId,
            eventId: eventId,
            uid: uid,
            blockStart: block.blockStart,
          );
      return null;
    } catch (error) {
      final optimistic = <String, bool>{
        ...state.optimisticAvailabilityByBlockId,
      }..remove(blockId);
      final pending = <String>{...state.pendingBlockIds}..remove(blockId);
      state = state.copyWith(
        optimisticAvailabilityByBlockId: optimistic,
        pendingBlockIds: pending,
      );
      return userFriendlyErrorMessage(error);
    }
  }

  void reconcileWithPeriods({
    required List<Period> periods,
    required String uid,
  }) {
    if (state.optimisticAvailabilityByBlockId.isEmpty &&
        state.pendingBlockIds.isEmpty) {
      return;
    }

    final actualManagedBlockIds = <String>{
      for (final period in periods)
        if (period.userId == uid && isManagedHourBlockPeriod(period))
          hourBlockPeriodId(uid: uid, blockStart: period.periodStart),
    };

    final nextOptimistic = <String, bool>{
      ...state.optimisticAvailabilityByBlockId,
    };
    final nextPending = <String>{...state.pendingBlockIds};

    for (final entry in state.optimisticAvailabilityByBlockId.entries) {
      final actualAvailability = actualManagedBlockIds.contains(entry.key);
      if (actualAvailability == entry.value) {
        nextOptimistic.remove(entry.key);
        nextPending.remove(entry.key);
      }
    }

    if (!mapEquals(nextOptimistic, state.optimisticAvailabilityByBlockId) ||
        !setEquals(nextPending, state.pendingBlockIds)) {
      state = state.copyWith(
        optimisticAvailabilityByBlockId: nextOptimistic,
        pendingBlockIds: nextPending,
      );
    }
  }
}
