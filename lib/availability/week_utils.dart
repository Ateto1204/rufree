DateTime startOfWeekMonday(DateTime dateTime) {
  final localDate = DateTime(dateTime.year, dateTime.month, dateTime.day);
  final daysFromMonday = localDate.weekday - DateTime.monday; // Mon=0 ... Sun=6
  return localDate.subtract(Duration(days: daysFromMonday));
}

DateTime endOfWeekExclusive(DateTime weekStart) {
  return weekStart.add(const Duration(days: 7));
}

String dayKeyFromLocalDate(DateTime dateTime) {
  final y = dateTime.year.toString().padLeft(4, '0');
  final m = dateTime.month.toString().padLeft(2, '0');
  final d = dateTime.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

bool isSameLocalCalendarDate(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

bool weekIntersectsRangeInclusive({
  required DateTime weekStart,
  required DateTime rangeStart,
  required DateTime rangeEndInclusive,
}) {
  final weekEnd = endOfWeekExclusive(weekStart);
  final endsBeforeWeek =
      rangeEndInclusive.isBefore(weekStart) && !rangeEndInclusive.isAtSameMomentAs(weekStart);
  if (endsBeforeWeek) return false;
  if (!rangeStart.isBefore(weekEnd)) return false;
  return true;
}

DateTime clampDateTimeToRangeInclusive({
  required DateTime value,
  required DateTime start,
  required DateTime endInclusive,
}) {
  if (value.isBefore(start)) return start;
  if (value.isAfter(endInclusive)) return endInclusive;
  return value;
}
