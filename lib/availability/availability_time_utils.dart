DateTime normalizeFirestoreDateTime(DateTime value) => value.toLocal();

int normalizedComparisonEpochMillis(DateTime value) {
  return normalizeFirestoreDateTime(value).toUtc().millisecondsSinceEpoch;
}

DateTime buildHourBlockStart({required DateTime day, required int hourStart}) {
  final normalizedDay = DateTime(day.year, day.month, day.day);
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
