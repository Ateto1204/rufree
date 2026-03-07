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

String hourBlockPeriodId({required String uid, required DateTime blockStart}) {
  final year = blockStart.year.toString().padLeft(4, '0');
  final month = blockStart.month.toString().padLeft(2, '0');
  final day = blockStart.day.toString().padLeft(2, '0');
  final hour = blockStart.hour.toString().padLeft(2, '0');
  return '${uid}_$year$month${day}_$hour';
}

bool overlapsHourBlock(
  Period period,
  DateTime blockStart, {
  Duration blockDuration = availabilitySubBlockDuration,
}) {
  final blockEnd = blockStart.add(blockDuration);
  return period.periodStart.isBefore(blockEnd) &&
      period.periodEnd.isAfter(blockStart);
}

bool isManagedHourBlockPeriod(Period period) {
  final normalizedStart = buildHourBlockStart(
    day: period.periodStart,
    hourStart: period.periodStart.hour,
  );

  return period.id ==
          hourBlockPeriodId(uid: period.userId, blockStart: normalizedStart) &&
      period.periodStart.isAtSameMomentAs(normalizedStart) &&
      period.periodEnd.difference(period.periodStart) ==
          availabilitySubBlockDuration;
}

class HourBlockAvailability {
  const HourBlockAvailability({
    required this.dayKey,
    required this.blockStart,
    required this.blockEnd,
    required this.availableCount,
    required this.isCurrentUserAvailable,
    required this.hasCurrentUserLegacyAvailability,
    required this.currentUserBlockId,
  });

  final String dayKey;
  final DateTime blockStart;
  final DateTime blockEnd;
  final int availableCount;
  final bool isCurrentUserAvailable;

  /// Legacy free-form periods can overlap a block without being represented by
  /// the deterministic 1-hour doc id used by the toggle grid. Those blocks are
  /// shown, but editing is blocked so we don't accidentally split old data.
  final bool hasCurrentUserLegacyAvailability;
  final String? currentUserBlockId;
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
  required List<Period> periods,
  required DateTime weekStart,
  required DateTime eventStart,
  required DateTime eventEnd,
  String? currentUserUid,
  Map<String, bool> optimisticAvailabilityByBlockId = const <String, bool>{},
  int firstHour = availabilityFirstHour,
  int lastHourExclusive = availabilityLastHourExclusive,
  Duration slotDuration = availabilitySlotDuration,
}) {
  final normalizedEventStart = normalizeFirestoreDateTime(eventStart);
  final normalizedEventEnd = normalizeFirestoreDateTime(eventEnd);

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

        final overlappingUsers = <String>{};
        var hasCurrentUserLegacyAvailability = false;
        var hasCurrentUserManagedAvailability = false;
        final currentUserBlockId = currentUserUid == null
            ? null
            : hourBlockPeriodId(uid: currentUserUid, blockStart: blockStart);

        for (final period in dayPeriods) {
          if (!overlapsHourBlock(period, blockStart)) {
            continue;
          }

          overlappingUsers.add(period.userId);
          if (currentUserUid != null && period.userId == currentUserUid) {
            final isManaged =
                currentUserBlockId != null &&
                period.id == currentUserBlockId &&
                isManagedHourBlockPeriod(period);
            if (isManaged) {
              hasCurrentUserManagedAvailability = true;
            } else {
              hasCurrentUserLegacyAvailability = true;
            }
          }
        }

        var isCurrentUserAvailable =
            currentUserUid != null && overlappingUsers.contains(currentUserUid);
        if (currentUserUid != null &&
            currentUserBlockId != null &&
            optimisticAvailabilityByBlockId.containsKey(currentUserBlockId)) {
          final optimistic =
              optimisticAvailabilityByBlockId[currentUserBlockId]!;
          if (optimistic) {
            overlappingUsers.add(currentUserUid);
          } else {
            overlappingUsers.remove(currentUserUid);
          }
          isCurrentUserAvailable = optimistic;
          hasCurrentUserManagedAvailability = optimistic;
        }

        blocks.add(
          HourBlockAvailability(
            dayKey: dayKey,
            blockStart: blockStart,
            blockEnd: blockEnd,
            availableCount: overlappingUsers.length,
            isCurrentUserAvailable:
                isCurrentUserAvailable || hasCurrentUserManagedAvailability,
            hasCurrentUserLegacyAvailability: hasCurrentUserLegacyAvailability,
            currentUserBlockId: currentUserBlockId,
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
