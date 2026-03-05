import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'availability_providers.dart';
import 'week_utils.dart';

class WeekHeader extends ConsumerWidget {
  const WeekHeader({
    super.key,
    required this.eventStart,
    required this.eventEnd,
  });

  final DateTime eventStart;
  final DateTime eventEnd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weekStart = ref.watch(selectedWeekStartProvider);
    final prevWeekStart = weekStart.subtract(const Duration(days: 7));
    final nextWeekStart = weekStart.add(const Duration(days: 7));

    final canPrev = weekIntersectsRangeInclusive(
      weekStart: prevWeekStart,
      rangeStart: eventStart,
      rangeEndInclusive: eventEnd,
    );
    final canNext = weekIntersectsRangeInclusive(
      weekStart: nextWeekStart,
      rangeStart: eventStart,
      rangeEndInclusive: eventEnd,
    );

    final localizations = MaterialLocalizations.of(context);
    final weekEndInclusive = weekStart.add(const Duration(days: 6));
    final label =
        '${localizations.formatShortDate(weekStart)} – ${localizations.formatShortDate(weekEndInclusive)}';

    return Row(
      children: [
        IconButton(
          tooltip: 'Previous week',
          onPressed: canPrev
              ? () => ref.read(selectedWeekStartProvider.notifier).state =
                  prevWeekStart
              : null,
          icon: const Icon(Icons.chevron_left),
        ),
        Expanded(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        IconButton(
          tooltip: 'Next week',
          onPressed: canNext
              ? () => ref.read(selectedWeekStartProvider.notifier).state =
                  nextWeekStart
              : null,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}

