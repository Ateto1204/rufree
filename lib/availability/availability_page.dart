import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/user_friendly_error.dart';
import 'availability_providers.dart';
import 'period.dart';
import 'time_slot_availability.dart';
import 'toggle_hour_block_controller.dart';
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

  Future<void> _toggleHourBlock(
    BuildContext context,
    WidgetRef ref, {
    required HourBlockAvailability block,
  }) async {
    final message = await ref
        .read(hourBlockToggleControllerProvider.notifier)
        .toggleHourBlockAvailability(
          groupId: groupId,
          eventId: eventId,
          uid: currentUserUid,
          block: block,
          eventStart: eventStart,
          eventEnd: eventEnd,
        );

    if (message == null || !context.mounted) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weekStart = ref.watch(selectedWeekStartProvider);
    final query = PeriodWeekQuery(
      groupId: groupId,
      eventId: eventId,
      weekStart: weekStart,
    );
    final periodsAsync = ref.watch(periodsForWeekProvider(query));
    final toggleState = ref.watch(hourBlockToggleControllerProvider);

    ref.listen<AsyncValue<List<Period>>>(periodsForWeekProvider(query), (
      _,
      next,
    ) {
      next.whenData((periods) {
        ref
            .read(hourBlockToggleControllerProvider.notifier)
            .reconcileWithPeriods(periods: periods, uid: currentUserUid);
      });
    });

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
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, _) => _AvailabilityErrorState(
                    message: userFriendlyErrorMessage(error),
                    onRetry: () =>
                        ref.invalidate(periodsForWeekProvider(query)),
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
                          currentUserUid: currentUserUid,
                          optimisticAvailabilityByBlockId:
                              toggleState.optimisticAvailabilityByBlockId,
                          pendingBlockIds: toggleState.pendingBlockIds,
                          onToggleHourBlock: (block) =>
                              _toggleHourBlock(context, ref, block: block),
                        ),
                      ),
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
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
