import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/user_friendly_error.dart';
import 'availability_providers.dart';
import 'create_period_sheet.dart';
import 'week_calendar_2d.dart';
import 'week_header.dart';
import 'week_utils.dart';

class AvailabilityPage extends StatelessWidget {
  const AvailabilityPage({
    super.key,
    required this.groupId,
    required this.eventId,
    required this.eventName,
    required this.eventStart,
    required this.eventEnd,
    required this.currentUserUid,
  });

  final String groupId;
  final String eventId;
  final String eventName;
  final DateTime eventStart;
  final DateTime eventEnd;
  final String currentUserUid;

  DateTime _initialWeekStart() {
    final anchor = clampDateTimeToRangeInclusive(
      value: DateTime.now(),
      start: eventStart,
      endInclusive: eventEnd,
    );
    return startOfWeekMonday(anchor);
  }

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        selectedWeekStartProvider.overrideWith((ref) => _initialWeekStart()),
      ],
      child: _AvailabilityView(
        groupId: groupId,
        eventId: eventId,
        eventName: eventName,
        eventStart: eventStart,
        eventEnd: eventEnd,
        currentUserUid: currentUserUid,
      ),
    );
  }
}

class _AvailabilityView extends ConsumerWidget {
  const _AvailabilityView({
    required this.groupId,
    required this.eventId,
    required this.eventName,
    required this.eventStart,
    required this.eventEnd,
    required this.currentUserUid,
  });

  final String groupId;
  final String eventId;
  final String eventName;
  final DateTime eventStart;
  final DateTime eventEnd;
  final String currentUserUid;

  Future<void> _showCreatePeriodSheetForDay(
    BuildContext context, {
    required DateTime selectedDay,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => CreatePeriodSheet(
        groupId: groupId,
        eventId: eventId,
        uid: currentUserUid,
        eventStart: eventStart,
        eventEnd: eventEnd,
        selectedDay: selectedDay,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weekStart = ref.watch(selectedWeekStartProvider);
    final periodsAsync = ref.watch(
      periodsForWeekProvider(
        PeriodWeekQuery(groupId: groupId, eventId: eventId, weekStart: weekStart),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(eventName)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WeekHeader(eventStart: eventStart, eventEnd: eventEnd),
              const SizedBox(height: 12),
              Expanded(
                child: periodsAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(),
                  ),
                  error: (error, _) => _AvailabilityErrorState(
                    message: userFriendlyErrorMessage(error),
                    onRetry: () => ref.invalidate(
                      periodsForWeekProvider(
                        PeriodWeekQuery(
                          groupId: groupId,
                          eventId: eventId,
                          weekStart: weekStart,
                        ),
                      ),
                    ),
                  ),
                  data: (periods) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: WeekCalendar2D(
                          weekStart: weekStart,
                          eventStart: eventStart,
                          eventEnd: eventEnd,
                          periods: periods,
                          onAddPeriodForDay: (day) {
                            _showCreatePeriodSheetForDay(
                              context,
                              selectedDay: day,
                            );
                          },
                        ),
                      ),
                      if (periods.isEmpty) ...[
                        const SizedBox(height: 16),
                        const _AvailabilityEmptyState(),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvailabilityEmptyState extends StatelessWidget {
  const _AvailabilityEmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.event_busy,
              size: 56,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              'No availability yet',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Use the + button under any day to add availability for that column.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _AvailabilityErrorState extends StatelessWidget {
  const _AvailabilityErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 56,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 12),
            Text(
              "Couldn't load availability",
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
