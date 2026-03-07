import 'package:flutter/widgets.dart';

import 'period.dart';

@Deprecated('Use WeekCalendar2D instead.')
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

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
