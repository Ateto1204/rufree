import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/user_friendly_error.dart';
import 'availability_time_utils.dart';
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
    this.optimisticAvailabilityByBlockKey = const <String, bool>{},
    this.pendingBlockKeys = const <String>{},
  });

  final Map<String, bool> optimisticAvailabilityByBlockKey;
  final Set<String> pendingBlockKeys;

  HourBlockToggleState copyWith({
    Map<String, bool>? optimisticAvailabilityByBlockKey,
    Set<String>? pendingBlockKeys,
  }) {
    return HourBlockToggleState(
      optimisticAvailabilityByBlockKey:
          optimisticAvailabilityByBlockKey ??
          this.optimisticAvailabilityByBlockKey,
      pendingBlockKeys: pendingBlockKeys ?? this.pendingBlockKeys,
    );
  }
}

class HourBlockToggleController
    extends AutoDisposeNotifier<HourBlockToggleState> {
  @override
  HourBlockToggleState build() => const HourBlockToggleState();

  Future<String?> toggleAvailability({
    required String groupId,
    required String eventId,
    required String uid,
    required HourBlockAvailability block,
  }) async {
    final blockKey = block.toggleKey;
    if (uid.trim().isEmpty) {
      return 'You must be signed in.';
    }
    if (state.pendingBlockKeys.contains(blockKey)) {
      return null;
    }

    final desiredAvailability =
        !(state.optimisticAvailabilityByBlockKey[blockKey] ??
            block.isCurrentUserAvailable);

    state = state.copyWith(
      optimisticAvailabilityByBlockKey: <String, bool>{
        ...state.optimisticAvailabilityByBlockKey,
        blockKey: desiredAvailability,
      },
      pendingBlockKeys: <String>{...state.pendingBlockKeys, blockKey},
    );

    try {
      await ref
          .read(periodRepositoryProvider)
          .toggleAvailability(
            groupId: groupId,
            eventId: eventId,
            userId: uid,
            date: block.date,
            hourIndex: block.hourIndex,
          );
      final pending = <String>{...state.pendingBlockKeys}..remove(blockKey);
      state = state.copyWith(pendingBlockKeys: pending);
      return null;
    } catch (error) {
      final optimistic = <String, bool>{
        ...state.optimisticAvailabilityByBlockKey,
      }..remove(blockKey);
      final pending = <String>{...state.pendingBlockKeys}..remove(blockKey);
      state = state.copyWith(
        optimisticAvailabilityByBlockKey: optimistic,
        pendingBlockKeys: pending,
      );
      return userFriendlyErrorMessage(error);
    }
  }

  void reconcileWithPeriodTables({
    required List<PeriodTable> periodTables,
    required String uid,
  }) {
    if (state.optimisticAvailabilityByBlockKey.isEmpty &&
        state.pendingBlockKeys.isEmpty) {
      return;
    }

    final actualAvailabilityByBlockKey = <String, bool>{
      for (final table in periodTables)
        if (table.userId == uid)
          for (var index = 0; index < periodTableHoursPerDay; index++)
            if (table.availablePeriods[index])
              hourBlockOptimisticKey(
                dateKey: table.dateKey,
                hourIndex: index,
              ): true,
    };

    final nextOptimistic = <String, bool>{
      ...state.optimisticAvailabilityByBlockKey,
    };
    final nextPending = <String>{...state.pendingBlockKeys};

    for (final entry in state.optimisticAvailabilityByBlockKey.entries) {
      final actualAvailability = actualAvailabilityByBlockKey[entry.key] ?? false;
      if (actualAvailability == entry.value) {
        nextOptimistic.remove(entry.key);
        nextPending.remove(entry.key);
      }
    }

    if (!mapEquals(nextOptimistic, state.optimisticAvailabilityByBlockKey) ||
        !setEquals(nextPending, state.pendingBlockKeys)) {
      state = state.copyWith(
        optimisticAvailabilityByBlockKey: nextOptimistic,
        pendingBlockKeys: nextPending,
      );
    }
  }
}
