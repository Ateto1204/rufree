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
    required this.currentUserUid,
    required this.optimisticAvailabilityByBlockId,
    required this.pendingBlockIds,
    required this.onToggleHourBlock,
  });

  final DateTime weekStart;
  final DateTime eventStart;
  final DateTime eventEnd;
  final List<Period> periods;
  final String currentUserUid;
  final Map<String, bool> optimisticAvailabilityByBlockId;
  final Set<String> pendingBlockIds;
  final Future<void> Function(HourBlockAvailability block) onToggleHourBlock;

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
  static const _slotHeight = 96.0;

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
      currentUserUid: widget.currentUserUid,
      optimisticAvailabilityByBlockId: widget.optimisticAvailabilityByBlockId,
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
                pendingBlockIds: widget.pendingBlockIds,
                onToggleHourBlock: widget.onToggleHourBlock,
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
              // The header, time axis, and full grid live in one composed table,
              // so horizontal and vertical gestures move a single 2D plane.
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
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Align(
            alignment: Alignment.topLeft,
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
    required this.pendingBlockIds,
    required this.onToggleHourBlock,
  });

  final double height;
  final TimeSlotAvailability slot;
  final Set<String> pendingBlockIds;
  final Future<void> Function(HourBlockAvailability block) onToggleHourBlock;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: height,
      child: Column(
        children: [
          for (var index = 0; index < slot.blocks.length; index++) ...[
            Expanded(
              child: _HourBlockCell(
                block: slot.blocks[index],
                isPending:
                    slot.blocks[index].currentUserBlockId != null &&
                    pendingBlockIds.contains(
                      slot.blocks[index].currentUserBlockId,
                    ),
                onTap: () => onToggleHourBlock(slot.blocks[index]),
              ),
            ),
            if (index < slot.blocks.length - 1)
              Container(height: 1, color: scheme.outlineVariant),
          ],
        ],
      ),
    );
  }
}

class _HourBlockCell extends StatelessWidget {
  const _HourBlockCell({
    required this.block,
    required this.isPending,
    required this.onTap,
  });

  final HourBlockAvailability block;
  final bool isPending;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    Color background;
    Color foreground;
    BoxBorder? border;
    if (block.isCurrentUserAvailable) {
      background = scheme.primaryContainer;
      foreground = scheme.onPrimaryContainer;
      border = Border.all(color: scheme.primary, width: 1.5);
    } else if (block.availableCount > 0) {
      background = scheme.secondaryContainer;
      foreground = scheme.onSecondaryContainer;
      border = Border.all(color: scheme.outlineVariant);
    } else {
      background = scheme.surfaceContainerLow;
      foreground = scheme.onSurfaceVariant;
      border = Border.all(color: scheme.outlineVariant);
    }

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 120),
      opacity: isPending ? 0.65 : 1,
      child: Material(
        color: background,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(border: border),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Center(
              child: Text(
                '${block.availableCount}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: foreground,
                  fontWeight: block.isCurrentUserAvailable
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
            ),
          ),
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
