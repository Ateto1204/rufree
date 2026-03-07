import 'package:flutter/material.dart';

import 'period.dart';
import 'time_slot_availability.dart';
import 'week_utils.dart';

class WeekCalendar2D extends StatefulWidget {
  const WeekCalendar2D({
    super.key,
    required this.weekStart,
    required this.eventStart,
    required this.eventEnd,
    required this.periods,
    required this.onAddPeriodForDay,
  });

  final DateTime weekStart;
  final DateTime eventStart;
  final DateTime eventEnd;
  final List<Period> periods;
  final void Function(DateTime day) onAddPeriodForDay;

  @override
  State<WeekCalendar2D> createState() => _WeekCalendar2DState();
}

class _WeekCalendar2DState extends State<WeekCalendar2D> {
  static const _weekdays = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const _timeAxisWidth = 92.0;
  static const _dayColumnWidth = 112.0;
  static const _headerHeight = 54.0;
  static const _footerHeight = 52.0;
  static const _slotHeight = 56.0;

  late final ScrollController _horizontalScrollController;
  late final ScrollController _verticalScrollController;

  @override
  void initState() {
    super.initState();
    _horizontalScrollController = ScrollController();
    _verticalScrollController = ScrollController();
  }

  @override
  void dispose() {
    _horizontalScrollController.dispose();
    _verticalScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final days = buildWeekDays(widget.weekStart);
    final slotAvailabilityByDay = buildWeekSlotAvailability(
      periods: widget.periods,
      weekStart: widget.weekStart,
      eventStart: widget.eventStart,
      eventEnd: widget.eventEnd,
    );
    final firstDayKey = dayKeyFromLocalDate(days.first);
    final timeAxisSlots =
        slotAvailabilityByDay[firstDayKey] ?? const <TimeSlotAvailability>[];
    final slotCount = timeAxisSlots.length;
    final tableWidth = _timeAxisWidth + (_dayColumnWidth * days.length);
    final scheme = Theme.of(context).colorScheme;

    final rows = <TableRow>[
      TableRow(
        children: [
          const _CornerCell(height: _headerHeight),
          for (var index = 0; index < days.length; index++)
            DayHeaderCell(
              weekday: _weekdays[index],
              date: days[index],
              height: _headerHeight,
              enabled: _dayIntersectsEvent(
                dayStart: days[index],
                dayEndExclusive: days[index].add(const Duration(days: 1)),
                eventStart: widget.eventStart,
                eventEndInclusive: widget.eventEnd,
              ),
            ),
        ],
      ),
      for (var slotIndex = 0; slotIndex < slotCount; slotIndex++)
        TableRow(
          children: [
            TimeAxisCell(
              height: _slotHeight,
              slotStart: timeAxisSlots[slotIndex].slotStart,
              slotEnd: timeAxisSlots[slotIndex].slotEnd,
            ),
            for (final day in days)
              AvailabilitySlotCell(
                height: _slotHeight,
                slot:
                    slotAvailabilityByDay[dayKeyFromLocalDate(day)]![slotIndex],
              ),
          ],
        ),
      TableRow(
        children: [
          const _CornerCell(height: _footerHeight),
          for (final day in days)
            _DayAddButtonCell(
              height: _footerHeight,
              onPressed: () => widget.onAddPeriodForDay(day),
            ),
        ],
      ),
    ];

    return Card(
      clipBehavior: Clip.antiAlias,
      child: DecoratedBox(
        decoration: BoxDecoration(color: scheme.surface),
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: SingleChildScrollView(
            controller: _horizontalScrollController,
            primary: false,
            physics: const ClampingScrollPhysics(),
            scrollDirection: Axis.horizontal,
            child: SingleChildScrollView(
              controller: _verticalScrollController,
              primary: false,
              physics: const ClampingScrollPhysics(),
              scrollDirection: Axis.vertical,
              // The full calendar table sits inside one composed child so the
              // header row, time axis, slot cells, and add buttons move as a
              // single 2D surface rather than synced independent scrollables.
              child: SizedBox(
                width: tableWidth,
                child: Table(
                  border: TableBorder(
                    top: BorderSide(color: scheme.outlineVariant),
                    left: BorderSide(color: scheme.outlineVariant),
                    right: BorderSide(color: scheme.outlineVariant),
                    bottom: BorderSide(color: scheme.outlineVariant),
                    horizontalInside: BorderSide(color: scheme.outlineVariant),
                    verticalInside: BorderSide(color: scheme.outlineVariant),
                  ),
                  columnWidths: {
                    0: const FixedColumnWidth(_timeAxisWidth),
                    for (var index = 0; index < days.length; index++)
                      index + 1: const FixedColumnWidth(_dayColumnWidth),
                  },
                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                  children: rows,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DayHeaderCell extends StatelessWidget {
  const DayHeaderCell({
    super.key,
    required this.weekday,
    required this.date,
    required this.height,
    required this.enabled,
  });

  final String weekday;
  final DateTime date;
  final double height;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = enabled ? scheme.onSurface : scheme.outline;

    return SizedBox(
      height: height,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              weekday,
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(color: color),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),
            Text(
              '${date.month}/${date.day}',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: color),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class TimeAxisCell extends StatelessWidget {
  const TimeAxisCell({
    super.key,
    required this.height,
    required this.slotStart,
    required this.slotEnd,
  });

  final double height;
  final DateTime slotStart;
  final DateTime slotEnd;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(color: scheme.surfaceContainerLowest),
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '${_formatSlotTime(slotStart)}–${_formatSlotTime(slotEnd, slotStart: slotStart)}',
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
        ),
      ),
    );
  }
}

class AvailabilitySlotCell extends StatelessWidget {
  const AvailabilitySlotCell({
    super.key,
    required this.height,
    required this.slot,
  });

  final double height;
  final TimeSlotAvailability slot;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isActive = slot.intersectsEventDuration;
    final hasAvailability = slot.availableCount > 0;

    Color background;
    Color foreground;
    if (!isActive) {
      background = scheme.surfaceContainerLowest;
      foreground = scheme.outline;
    } else if (hasAvailability) {
      background = scheme.primaryContainer;
      foreground = scheme.onPrimaryContainer;
    } else {
      background = scheme.surfaceContainerLow;
      foreground = scheme.onSurfaceVariant;
    }

    final label = hasAvailability ? '${slot.availableCount}' : '-';

    return DecoratedBox(
      decoration: BoxDecoration(color: background),
      child: SizedBox(
        height: height,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: foreground,
                fontWeight: hasAvailability ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DayAddButtonCell extends StatelessWidget {
  const _DayAddButtonCell({required this.height, required this.onPressed});

  final double height;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Center(
        child: IconButton.filledTonal(
          tooltip: 'Add availability',
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints.tightFor(width: 36, height: 36),
          padding: EdgeInsets.zero,
          iconSize: 18,
          onPressed: onPressed,
          icon: const Icon(Icons.add),
        ),
      ),
    );
  }
}

class _CornerCell extends StatelessWidget {
  const _CornerCell({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: height);
  }
}

String _formatSlotTime(DateTime value, {DateTime? slotStart}) {
  final start = slotStart ?? value;
  final endOfDay = DateTime(start.year, start.month, start.day + 1);
  if (value.isAtSameMomentAs(endOfDay)) {
    return '24:00';
  }

  final hour = value.hour.toString().padLeft(2, '0');
  final minute = value.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

bool _dayIntersectsEvent({
  required DateTime dayStart,
  required DateTime dayEndExclusive,
  required DateTime eventStart,
  required DateTime eventEndInclusive,
}) {
  if (!eventStart.isBefore(dayEndExclusive)) return false;
  if (eventEndInclusive.isBefore(dayStart)) return false;
  return true;
}
