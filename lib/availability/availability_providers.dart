import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'period.dart';
import 'period_repository.dart';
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

final periodsForWeekProvider =
    StreamProvider.autoDispose.family<List<Period>, PeriodWeekQuery>(
  (ref, query) {
    return ref.watch(periodRepositoryProvider).watchPeriodsForEventWeek(
          groupId: query.groupId,
          eventId: query.eventId,
          weekStart: query.weekStart,
        );
  },
);
