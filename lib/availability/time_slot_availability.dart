import 'period.dart';
import 'week_utils.dart';

const availabilitySlotMinutes = 120;
const availabilitySlotDuration = Duration(minutes: availabilitySlotMinutes);
const availabilityFirstHour = 0;
const availabilityLastHourExclusive = 24;

List<DateTime> buildWeekDays(DateTime weekStart) {
  return List<DateTime>.generate(
    7,
    (index) => weekStart.add(Duration(days: index)),
    growable: false,
  );
}

List<DateTime> buildDaySlotStarts(
  DateTime day, {
  int firstHour = availabilityFirstHour,
  int lastHourExclusive = availabilityLastHourExclusive,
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

class TimeSlotAvailability {
  const TimeSlotAvailability({
    required this.dayKey,
    required this.slotStart,
    required this.slotEnd,
    required this.availableCount,
    required this.intersectsEventDuration,
  });

  final String dayKey;
  final DateTime slotStart;
  final DateTime slotEnd;
  final int availableCount;
  final bool intersectsEventDuration;
}

Map<String, List<TimeSlotAvailability>> buildWeekSlotAvailability({
  required List<Period> periods,
  required DateTime weekStart,
  required DateTime eventStart,
  required DateTime eventEnd,
  int firstHour = availabilityFirstHour,
  int lastHourExclusive = availabilityLastHourExclusive,
  Duration slotDuration = availabilitySlotDuration,
}) {
  final periodsByDayKey = <String, List<Period>>{};
  for (final period in periods) {
    (periodsByDayKey[period.dayKey] ??= <Period>[]).add(period);
  }

  final result = <String, List<TimeSlotAvailability>>{};
  for (final day in buildWeekDays(weekStart)) {
    final dayKey = dayKeyFromLocalDate(day);
    final dayPeriods = periodsByDayKey[dayKey] ?? const <Period>[];

    final slots = <TimeSlotAvailability>[];
    for (final slotStart in buildDaySlotStarts(
      day,
      firstHour: firstHour,
      lastHourExclusive: lastHourExclusive,
      slotDuration: slotDuration,
    )) {
      final slotEnd = slotStart.add(slotDuration);

      final overlappingUsers = <String>{};
      for (final period in dayPeriods) {
        final overlaps =
            period.periodStart.isBefore(slotEnd) && period.periodEnd.isAfter(slotStart);
        if (overlaps) {
          overlappingUsers.add(period.userId);
        }
      }

      slots.add(
        TimeSlotAvailability(
          dayKey: dayKey,
          slotStart: slotStart,
          slotEnd: slotEnd,
          availableCount: overlappingUsers.length,
          intersectsEventDuration:
              eventStart.isBefore(slotEnd) && eventEnd.isAfter(slotStart),
        ),
      );
    }

    result[dayKey] = slots;
  }

  return result;
}
