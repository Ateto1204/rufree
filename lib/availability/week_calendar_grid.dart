import 'package:flutter/material.dart';

import 'period.dart';
import 'period_block.dart';
import 'week_utils.dart';

class WeekCalendarGrid extends StatelessWidget {
  const WeekCalendarGrid({
    super.key,
    required this.weekStart,
    required this.eventStart,
    required this.eventEnd,
    required this.periods,
    required this.currentUserUid,
    required this.onAddPeriodForDay,
  });

  final DateTime weekStart;
  final DateTime eventStart;
  final DateTime eventEnd;
  final List<Period> periods;
  final String currentUserUid;
  final void Function(DateTime day) onAddPeriodForDay;

  static const _weekdays = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final periodsByDayKey = <String, List<Period>>{};
    for (final period in periods) {
      (periodsByDayKey[period.dayKey] ??= <Period>[]).add(period);
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List.generate(7, (index) {
            final dayStart = weekStart.add(Duration(days: index));
            final dayEnd = dayStart.add(const Duration(days: 1));
            final dayKey = dayKeyFromLocalDate(dayStart);

            final inEventRange = _dayIntersectsEvent(
              dayStart: dayStart,
              dayEndExclusive: dayEnd,
              eventStart: eventStart,
              eventEndInclusive: eventEnd,
            );

            final dayPeriods = periodsByDayKey[dayKey] ?? const <Period>[];
            final canCreateForDay = inEventRange;

            return Expanded(
              child: Container(
                decoration: BoxDecoration(
                  border: Border(
                    left: index == 0
                        ? BorderSide.none
                        : BorderSide(color: scheme.outlineVariant),
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _DayHeader(
                      weekday: _weekdays[index],
                      date: dayStart,
                      enabled: inEventRange,
                    ),
                    const SizedBox(height: 8),
                    if (dayPeriods.isEmpty)
                      Text(
                        '—',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: scheme.outline,
                            ),
                      )
                    else
                      ...dayPeriods.map((period) {
                        final isMe = period.userId == currentUserUid;
                        final userLabel =
                            isMe ? 'Me' : _shortUid(period.userId);
                        final start = period.periodStart.isBefore(dayStart)
                            ? dayStart
                            : period.periodStart;
                        final end = period.periodEnd.isAfter(dayEnd)
                            ? dayEnd
                            : period.periodEnd;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: PeriodBlock(
                            userLabel: userLabel,
                            isMe: isMe,
                            location: period.location,
                            start: start,
                            end: end,
                          ),
                        );
                      }),
                    const SizedBox(height: 4),
                    Center(
                      child: IconButton.filledTonal(
                        tooltip: 'Add availability',
                        visualDensity: VisualDensity.compact,
                        constraints:
                            const BoxConstraints.tightFor(width: 36, height: 36),
                        padding: EdgeInsets.zero,
                        iconSize: 18,
                        onPressed: canCreateForDay
                            ? () => onAddPeriodForDay(dayStart)
                            : null,
                        icon: const Icon(Icons.add),
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                ),
              ),
            );
          }),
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

    return Column(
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
    );
  }
}

String _shortUid(String uid) {
  if (uid.length <= 6) return uid;
  return uid.substring(0, 6);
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
