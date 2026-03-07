import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'period.dart';
import 'period_repository.dart';
import 'time_slot_availability.dart';
import 'week_utils.dart';

final selectedWeekStartProvider = StateProvider.autoDispose<DateTime>((ref) {
  return startOfWeekMonday(DateTime.now());
});

class PeriodWeekQuery {
  const PeriodWeekQuery({
    required this.groupId,
    required this.eventId,
    required this.weekStart,
  });

  final String groupId;
  final String eventId;
  final DateTime weekStart;

  DateTime get weekEnd => endOfWeekExclusive(weekStart);

  @override
  bool operator ==(Object other) {
    return other is PeriodWeekQuery &&
        other.groupId == groupId &&
        other.eventId == eventId &&
        other.weekStart == weekStart;
  }

  @override
  int get hashCode => Object.hash(groupId, eventId, weekStart);
}

class MyPeriodWeekQuery {
  const MyPeriodWeekQuery({required this.weekQuery, required this.userId});

  final PeriodWeekQuery weekQuery;
  final String userId;

  @override
  bool operator ==(Object other) {
    return other is MyPeriodWeekQuery &&
        other.weekQuery == weekQuery &&
        other.userId == userId;
  }

  @override
  int get hashCode => Object.hash(weekQuery, userId);
}

final periodTablesForWeekProvider =
    StreamProvider.autoDispose.family<List<PeriodTable>, PeriodWeekQuery>((
      ref,
      query,
    ) {
      return ref.watch(periodRepositoryProvider).watchPeriodTablesForWeek(
            groupId: query.groupId,
            eventId: query.eventId,
            weekStart: query.weekStart,
            weekEnd: query.weekEnd,
          );
    });

final countsByDateProvider =
    Provider.autoDispose.family<Map<String, List<int>>, PeriodWeekQuery>((
      ref,
      query,
    ) {
      final periodTables =
          ref.watch(periodTablesForWeekProvider(query)).valueOrNull ??
          const <PeriodTable>[];
      return buildAvailabilityCountsByDate(
        periodTables: periodTables,
        weekStart: query.weekStart,
      );
    });

final myAvailabilityByDateProvider = Provider.autoDispose
    .family<Map<String, List<bool>>, MyPeriodWeekQuery>((ref, query) {
      final periodTables =
          ref.watch(periodTablesForWeekProvider(query.weekQuery)).valueOrNull ??
          const <PeriodTable>[];
      return buildMyAvailabilityByDate(
        periodTables: periodTables,
        weekStart: query.weekQuery.weekStart,
        userId: query.userId,
      );
    });
