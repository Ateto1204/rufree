import 'package:flutter/foundation.dart';

DateTime normalizeFirestoreDateTime(DateTime value) => value.toLocal();

DateTime localMidnightDate(DateTime value) {
  final local = normalizeFirestoreDateTime(value);
  return DateTime(local.year, local.month, local.day);
}

int normalizedComparisonEpochMillis(DateTime value) {
  return normalizeFirestoreDateTime(value).toUtc().millisecondsSinceEpoch;
}

DateTime buildHourBlockStart({required DateTime day, required int hourStart}) {
  final normalizedDay = localMidnightDate(day);
  return DateTime(
    normalizedDay.year,
    normalizedDay.month,
    normalizedDay.day,
    hourStart,
  );
}

DateTime buildHourBlockEnd(
  DateTime blockStart, {
  Duration duration = const Duration(hours: 1),
}) {
  return blockStart.add(duration);
}

String compactDateKeyFromLocalDate(DateTime dateTime) {
  final local = localMidnightDate(dateTime);
  final y = local.year.toString().padLeft(4, '0');
  final m = local.month.toString().padLeft(2, '0');
  final d = local.day.toString().padLeft(2, '0');
  return '$y$m$d';
}

String periodTableDocumentId({
  required String userId,
  required DateTime date,
}) {
  return '${userId}_${compactDateKeyFromLocalDate(date)}';
}

String hourBlockOptimisticKey({
  required String dateKey,
  required int hourIndex,
}) {
  return '$dateKey#$hourIndex';
}

List<bool> computeAllowedMaskForDay({
  required DateTime eventStart,
  required DateTime eventEndExclusive,
  required DateTime dayStartLocal,
  bool debugLog = false,
}) {
  final normalizedEventStart = normalizeFirestoreDateTime(eventStart);
  final normalizedEventEndExclusive = normalizeFirestoreDateTime(
    eventEndExclusive,
  );
  final normalizedDayStart = localMidnightDate(dayStartLocal);
  final eventStartMillis = normalizedComparisonEpochMillis(normalizedEventStart);
  final eventEndMillis = normalizedComparisonEpochMillis(
    normalizedEventEndExclusive,
  );

  return List<bool>.generate(24, (hourIndex) {
    final blockStart = buildHourBlockStart(
      day: normalizedDayStart,
      hourStart: hourIndex,
    );
    final blockEnd = buildHourBlockEnd(blockStart);
    final blockStartMillis = normalizedComparisonEpochMillis(blockStart);
    final blockEndMillis = normalizedComparisonEpochMillis(blockEnd);
    final allowed =
        blockStartMillis < eventEndMillis && blockEndMillis > eventStartMillis;

    assert(() {
      if (debugLog) {
        debugPrint(
          '[AvailabilityMask] '
          'eventStart(local: $normalizedEventStart, utc: ${normalizedEventStart.toUtc()}), '
          'eventEndExclusive(local: $normalizedEventEndExclusive, utc: ${normalizedEventEndExclusive.toUtc()}), '
          'dayStart(local: $normalizedDayStart, utc: ${normalizedDayStart.toUtc()}), '
          'blockStart(local: $blockStart, utc: ${blockStart.toUtc()}), '
          'blockEnd(local: $blockEnd, utc: ${blockEnd.toUtc()}), '
          'hourIndex: $hourIndex, '
          'allowed: $allowed',
        );
      }
      return true;
    }());

    return allowed;
  }, growable: false);
}
