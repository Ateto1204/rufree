import 'package:flutter_test/flutter_test.dart';
import 'package:urfree/availability/availability_time_utils.dart';
import 'package:urfree/availability/period.dart';
import 'package:urfree/availability/time_slot_availability.dart';

List<bool> _availability(List<int> enabledHours) {
  final values = List<bool>.filled(periodTableHoursPerDay, false);
  for (final hour in enabledHours) {
    values[hour] = true;
  }
  return values;
}

void main() {
  test('buildAvailabilityCountsByDate counts users per hour', () {
    final weekStart = DateTime(2026, 3, 2);
    final tables = <PeriodTable>[
      PeriodTable(
        id: 'u1_20260304',
        eventId: 'event-1',
        userId: 'u1',
        date: DateTime(2026, 3, 4),
        availablePeriods: _availability(<int>[9, 10]),
        createdAt: null,
      ),
      PeriodTable(
        id: 'u2_20260304',
        eventId: 'event-1',
        userId: 'u2',
        date: DateTime(2026, 3, 4),
        availablePeriods: _availability(<int>[10]),
        createdAt: null,
      ),
    ];

    final counts = buildAvailabilityCountsByDate(
      periodTables: tables,
      weekStart: weekStart,
    );

    expect(counts['2026-03-04']![9], 1);
    expect(counts['2026-03-04']![10], 2);
    expect(counts['2026-03-04']![11], 0);
  });

  test('buildMyAvailabilityByDate returns only the current user table', () {
    final weekStart = DateTime(2026, 3, 2);
    final tables = <PeriodTable>[
      PeriodTable(
        id: 'u1_20260304',
        eventId: 'event-1',
        userId: 'u1',
        date: DateTime(2026, 3, 4),
        availablePeriods: _availability(<int>[8, 9]),
        createdAt: null,
      ),
      PeriodTable(
        id: 'u2_20260304',
        eventId: 'event-1',
        userId: 'u2',
        date: DateTime(2026, 3, 4),
        availablePeriods: _availability(<int>[9]),
        createdAt: null,
      ),
    ];

    final availability = buildMyAvailabilityByDate(
      periodTables: tables,
      weekStart: weekStart,
      userId: 'u1',
    );

    expect(availability['2026-03-04']![8], isTrue);
    expect(availability['2026-03-04']![9], isTrue);
    expect(availability['2026-03-04']![10], isFalse);
  });

  test('buildWeekSlotAvailability applies optimistic toggle to count and highlight', () {
    final weekStart = DateTime(2026, 3, 2);
    final countsByDate = <String, List<int>>{
      '2026-03-02': List<int>.filled(periodTableHoursPerDay, 0),
      '2026-03-03': List<int>.filled(periodTableHoursPerDay, 0),
      '2026-03-04': List<int>.filled(periodTableHoursPerDay, 0),
      '2026-03-05': List<int>.filled(periodTableHoursPerDay, 0),
      '2026-03-06': List<int>.filled(periodTableHoursPerDay, 0),
      '2026-03-07': List<int>.filled(periodTableHoursPerDay, 0),
      '2026-03-08': List<int>.filled(periodTableHoursPerDay, 0),
    };
    countsByDate['2026-03-04']![10] = 1;

    final myAvailabilityByDate = <String, List<bool>>{
      for (final entry in countsByDate.entries)
        entry.key: List<bool>.filled(periodTableHoursPerDay, false),
    };

    final optimisticKey = hourBlockOptimisticKey(
      dateKey: '2026-03-04',
      hourIndex: 10,
    );

    final slots = buildWeekSlotAvailability(
      weekStart: weekStart,
      eventStart: DateTime(2026, 3, 4, 0),
      eventEndExclusive: DateTime(2026, 3, 4, 23, 59),
      countsByDate: countsByDate,
      myAvailabilityByDate: myAvailabilityByDate,
      optimisticAvailabilityByBlockKey: <String, bool>{optimisticKey: true},
    );

    expect(slots['2026-03-04']!.length, 5);

    final tenOClockBlock = slots['2026-03-04']![1].blocks[1];
    expect(tenOClockBlock.hourIndex, 10);
    expect(tenOClockBlock.availableCount, 2);
    expect(tenOClockBlock.isCurrentUserAvailable, isTrue);

    final firstVisibleBlock = slots['2026-03-04']!.first.blocks.first;
    final lastVisibleBlock = slots['2026-03-04']!.last.blocks.last;
    expect(firstVisibleBlock.hourIndex, 6);
    expect(lastVisibleBlock.hourIndex, 20);
  });

  test('buildDaySlotStarts only returns visible 3-hour rows', () {
    final starts = buildDaySlotStarts(DateTime(2026, 3, 4));

    expect(starts.map((value) => value.hour).toList(), <int>[6, 9, 12, 15, 18]);
  });

  test('periodTableDocumentId uses deterministic user-day key', () {
    expect(
      periodTableDocumentId(
        userId: 'user-1',
        date: DateTime(2026, 3, 4, 15, 30),
      ),
      'user-1_20260304',
    );
  });
}
