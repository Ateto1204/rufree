import 'package:flutter/material.dart';

import 'period.dart';
import 'time_slot_availability.dart';
import 'week_utils.dart';

class WeekCalendarGrid extends StatefulWidget {
  const WeekCalendarGrid({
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
  State<WeekCalendarGrid> createState() => _WeekCalendarGridState();
}

class _WeekCalendarGridState extends State<WeekCalendarGrid> {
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
  static const _visibleSlots = 8;
  static const _firstHour = 0;
  static const _lastHourExclusive = 24;

  late final ScrollController _verticalScrollController;
  late final ScrollController _horizontalScrollController;

  @override
  void initState() {
    super.initState();
    _verticalScrollController = ScrollController();
    _horizontalScrollController = ScrollController();
  }

  @override
  void dispose() {
    _verticalScrollController.dispose();
    _horizontalScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final days = List<DateTime>.generate(
      7,
      (index) => widget.weekStart.add(Duration(days: index)),
      growable: false,
    );
    final slotAvailabilityByDay = buildWeekSlotAvailability(
      periods: widget.periods,
      weekStart: widget.weekStart,
      eventStart: widget.eventStart,
      eventEnd: widget.eventEnd,
      firstHour: _firstHour,
      lastHourExclusive: _lastHourExclusive,
    );
    final slotCount = _lastHourExclusive - _firstHour;
    final calendarWidth = _dayColumnWidth * days.length;
    final calendarBodyHeight = _slotHeight * _visibleSlots;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const SizedBox(width: _timeAxisWidth, height: _headerHeight),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _horizontalScrollController,
                    primary: false,
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: calendarWidth,
                      child: Row(
                        children: [
                          for (var index = 0; index < days.length; index++)
                            SizedBox(
                              width: _dayColumnWidth,
                              height: _headerHeight,
                              child: _DayHeader(
                                weekday: _weekdays[index],
                                date: days[index],
                                enabled: _dayIntersectsEvent(
                                  dayStart: days[index],
                                  dayEndExclusive:
                                      days[index].add(const Duration(days: 1)),
                                  eventStart: widget.eventStart,
                                  eventEndInclusive: widget.eventEnd,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 1),
            SizedBox(
              height: calendarBodyHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: _timeAxisWidth,
                    child: ListView.builder(
                      controller: _verticalScrollController,
                      primary: false,
                      physics: const ClampingScrollPhysics(),
                      itemCount: slotCount,
                      itemExtent: _slotHeight,
                      itemBuilder: (context, index) {
                        final hour = _firstHour + index;
                        return _TimeAxisCell(
                          startHour: hour,
                          endHour: (hour + 1) % 24,
                        );
                      },
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: _horizontalScrollController,
                      primary: false,
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        width: calendarWidth,
                        child: ListView.builder(
                          controller: _verticalScrollController,
                          primary: false,
                          physics: const ClampingScrollPhysics(),
                          itemCount: slotCount,
                          itemExtent: _slotHeight,
                          itemBuilder: (context, slotIndex) {
                            return Row(
                              children: [
                                for (final day in days)
                                  SizedBox(
                                    width: _dayColumnWidth,
                                    height: _slotHeight,
                                    child: _AvailabilitySlotCell(
                                      slot: slotAvailabilityByDay[
                                          dayKeyFromLocalDate(day)]![slotIndex],
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Row(
              children: [
                const SizedBox(width: _timeAxisWidth),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _horizontalScrollController,
                    primary: false,
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: calendarWidth,
                      child: Row(
                        children: [
                          for (final day in days)
                            SizedBox(
                              width: _dayColumnWidth,
                              height: _footerHeight,
                              child: Center(
                                child: IconButton.filledTonal(
                                  tooltip: 'Add availability',
                                  visualDensity: VisualDensity.compact,
                                  constraints: const BoxConstraints.tightFor(
                                    width: 36,
                                    height: 36,
                                  ),
                                  padding: EdgeInsets.zero,
                                  iconSize: 18,
                                  onPressed: () => widget.onAddPeriodForDay(day),
                                  icon: const Icon(Icons.add),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({
    required this.weekday,
    required this.date,
    required this.enabled,
  });

  final String weekday;
  final DateTime date;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = enabled ? scheme.onSurface : scheme.outline;

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              weekday,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),
            Text(
              '${date.month}/${date.day}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _TimeAxisCell extends StatelessWidget {
  const _TimeAxisCell({
    required this.startHour,
    required this.endHour,
  });

  final int startHour;
  final int endHour;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border(
          top: BorderSide(color: scheme.outlineVariant),
          right: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            '${_formatHour(startHour)}-${_formatHour(endHour)}',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
        ),
      ),
    );
  }
}

class _AvailabilitySlotCell extends StatelessWidget {
  const _AvailabilitySlotCell({required this.slot});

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

    final label = hasAvailability ? '${slot.availableCount} available' : '0';

    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        border: Border(
          top: BorderSide(color: scheme.outlineVariant),
          left: BorderSide(color: scheme.outlineVariant),
        ),
      ),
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
    );
  }
}

String _formatHour(int hour) {
  final normalized = hour % 24;
  return '${normalized.toString().padLeft(2, '0')}:00';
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
