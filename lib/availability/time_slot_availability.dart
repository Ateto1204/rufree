import 'availability_time_utils.dart';
import 'period.dart';
import 'week_utils.dart';

const availabilitySlotMinutes = 180;
const availabilitySubBlockMinutes = 60;
const availabilitySlotDuration = Duration(minutes: availabilitySlotMinutes);
const availabilitySubBlockDuration = Duration(
  minutes: availabilitySubBlockMinutes,
);
const availabilitySubBlocksPerSlot =
    availabilitySlotMinutes ~/ availabilitySubBlockMinutes;
const visibleStartHour = 6;
const visibleEndHourExclusive = 21;

List<DateTime> buildWeekDays(DateTime weekStart) {
  return List<DateTime>.generate(
    7,
    (index) => weekStart.add(Duration(days: index)),
    growable: false,
  );
}

List<DateTime> buildDaySlotStarts(
  DateTime day, {
  int firstHour = visibleStartHour,
  int lastHourExclusive = visibleEndHourExclusive,
  Duration slotDuration = availabilitySlotDuration,
}) {
  final slots = <DateTime>[];
  var slotStart = DateTime(day.year, day.month, day.day, firstHour);
  final dayEnd = DateTime(day.year, day.month, day.day, lastHourExclusive);

  while (slotStart.isBefore(dayEnd)) {
    slots.add(slotStart);
    slotStart = slotStart.add(slotDuration);
  }

  return slots;
}

Map<String, List<int>> buildAvailabilityCountsByDate({
  required List<PeriodTable> periodTables,
  required DateTime weekStart,
}) {
  final countsByDate = <String, List<int>>{
    for (final day in buildWeekDays(weekStart))
      dayKeyFromLocalDate(day): List<int>.filled(periodTableHoursPerDay, 0),
  };

  for (final periodTable in periodTables) {
    final counts = countsByDate[periodTable.dateKey];
    if (counts == null) continue;
    for (var index = 0; index < periodTableHoursPerDay; index++) {
      if (periodTable.availablePeriods[index]) {
        counts[index] += 1;
      }
    }
  }

  return countsByDate;
}

Map<String, List<bool>> buildMyAvailabilityByDate({
  required List<PeriodTable> periodTables,
  required DateTime weekStart,
  required String userId,
}) {
  final availabilityByDate = <String, List<bool>>{
    for (final day in buildWeekDays(weekStart))
      dayKeyFromLocalDate(day): List<bool>.filled(
        periodTableHoursPerDay,
        false,
      ),
  };

  for (final periodTable in periodTables) {
    if (periodTable.userId != userId) continue;
    final availability = availabilityByDate[periodTable.dateKey];
    if (availability == null) continue;
    for (var index = 0; index < periodTableHoursPerDay; index++) {
      availability[index] = periodTable.availablePeriods[index];
    }
  }

  return availabilityByDate;
}

class HourBlockAvailability {
  const HourBlockAvailability({
    required this.date,
    required this.dayKey,
    required this.hourIndex,
    required this.blockStart,
    required this.blockEnd,
    required this.availableCount,
    required this.isCurrentUserAvailable,
    required this.toggleKey,
  });

  final DateTime date;
  final String dayKey;
  final int hourIndex;
  final DateTime blockStart;
  final DateTime blockEnd;
  final int availableCount;
  final bool isCurrentUserAvailable;
  final String toggleKey;
}

class TimeSlotAvailability {
  const TimeSlotAvailability({
    required this.dayKey,
    required this.slotStart,
    required this.slotEnd,
    required this.blocks,
  });

  final String dayKey;
  final DateTime slotStart;
  final DateTime slotEnd;
  final List<HourBlockAvailability> blocks;
}

Map<String, List<TimeSlotAvailability>> buildWeekSlotAvailability({
  required DateTime weekStart,
  required DateTime eventStart,
  required DateTime eventEndExclusive,
  required Map<String, List<int>> countsByDate,
  required Map<String, List<bool>> myAvailabilityByDate,
  Map<String, bool> optimisticAvailabilityByBlockKey = const <String, bool>{},
  int firstHour = visibleStartHour,
  int lastHourExclusive = visibleEndHourExclusive,
  Duration slotDuration = availabilitySlotDuration,
}) {
  final result = <String, List<TimeSlotAvailability>>{};
  for (final day in buildWeekDays(weekStart)) {
    final dayKey = dayKeyFromLocalDate(day);
    final counts =
        countsByDate[dayKey] ?? List<int>.filled(periodTableHoursPerDay, 0);
    final myAvailability =
        myAvailabilityByDate[dayKey] ??
        List<bool>.filled(periodTableHoursPerDay, false);

    final slots = <TimeSlotAvailability>[];
    for (final slotStart in buildDaySlotStarts(
      day,
      firstHour: firstHour,
      lastHourExclusive: lastHourExclusive,
      slotDuration: slotDuration,
    )) {
      final blocks = <HourBlockAvailability>[];
      for (
        var blockIndex = 0;
        blockIndex < availabilitySubBlocksPerSlot;
        blockIndex++
      ) {
        final blockStart = buildHourBlockStart(
          day: day,
          hourStart: slotStart.hour + blockIndex,
        );
        final blockEnd = buildHourBlockEnd(
          blockStart,
          duration: availabilitySubBlockDuration,
        );
        // The UI only renders 06:00–21:00, but the stored table still spans
        // 24 hours. `blockStart.hour` is the real hour index in `available_periods`.
        final hourIndex = blockStart.hour;
        final toggleKey = hourBlockOptimisticKey(
          dateKey: dayKey,
          hourIndex: hourIndex,
        );
        final actualCount = counts[hourIndex];
        final actualAvailability = myAvailability[hourIndex];
        var displayCount = actualCount;
        var isCurrentUserAvailable = actualAvailability;

        final optimisticAvailability =
            optimisticAvailabilityByBlockKey[toggleKey];
        if (optimisticAvailability != null &&
            optimisticAvailability != actualAvailability) {
          displayCount += optimisticAvailability ? 1 : -1;
          if (displayCount < 0) {
            displayCount = 0;
          }
          isCurrentUserAvailable = optimisticAvailability;
        }

        blocks.add(
          HourBlockAvailability(
            date: day,
            dayKey: dayKey,
            hourIndex: hourIndex,
            blockStart: blockStart,
            blockEnd: blockEnd,
            availableCount: displayCount,
            isCurrentUserAvailable: isCurrentUserAvailable,
            toggleKey: toggleKey,
          ),
        );
      }

      slots.add(
        TimeSlotAvailability(
          dayKey: dayKey,
          slotStart: slotStart,
          slotEnd: slotStart.add(slotDuration),
          blocks: blocks,
        ),
      );
    }

    result[dayKey] = slots;
  }

  return result;
}
