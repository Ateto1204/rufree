import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../availability/availability_page.dart';
import '../core/user_friendly_error.dart';
import '../groups/group_provider.dart';
import 'create_event_sheet.dart';
import 'event.dart';
import 'group_events_provider.dart';

class EventPage extends ConsumerWidget {
  const EventPage({
    super.key,
    required this.groupId,
    required this.groupName,
    required this.uid,
  });

  final String groupId;
  final String groupName;
  final String uid;

  Future<void> _showCreateEventSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => CreateEventSheet(groupId: groupId, uid: uid),
    );
  }

  Future<void> _copyInviteLink(BuildContext context, String link) async {
    await Clipboard.setData(ClipboardData(text: link));
    if (!context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      const SnackBar(content: Text('Invitation link copied')),
    );
  }

  String _formatRange(BuildContext context, DateTime start, DateTime end) {
    final localizations = MaterialLocalizations.of(context);
    final startDate = localizations.formatShortDate(start);
    final startTime =
        localizations.formatTimeOfDay(TimeOfDay.fromDateTime(start));
    final endDate = localizations.formatShortDate(end);
    final endTime = localizations.formatTimeOfDay(TimeOfDay.fromDateTime(end));

    final sameDay =
        start.year == end.year && start.month == end.month && start.day == end.day;

    if (sameDay) return '$startDate $startTime – $endTime';
    return '$startDate $startTime – $endDate $endTime';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inviteLinkAsync = ref.watch(groupInviteLinkProvider(groupId));
    final eventsAsync = ref.watch(groupEventsProvider(groupId));

    return Scaffold(
      appBar: AppBar(title: Text(groupName)),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateEventSheet(context),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _InvitationLinkCard(
                inviteLinkAsync: inviteLinkAsync,
                onCopy: (link) => _copyInviteLink(context, link),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: eventsAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (error, _) => _EventsErrorState(
                    message: userFriendlyErrorMessage(error),
                    onRetry: () => ref.invalidate(groupEventsProvider(groupId)),
                  ),
                  data: (events) => events.isEmpty
                      ? _EventsEmptyState(
                          onCreate: () => _showCreateEventSheet(context),
                        )
                      : _EventsList(
                          groupId: groupId,
                          uid: uid,
                          events: events,
                          formatRange:
                              (start, end) => _formatRange(context, start, end),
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

class _InvitationLinkCard extends StatelessWidget {
  const _InvitationLinkCard({
    required this.inviteLinkAsync,
    required this.onCopy,
  });

  final AsyncValue<String> inviteLinkAsync;
  final ValueChanged<String> onCopy;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: inviteLinkAsync.when(
          loading: () => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text('Invitation Link'),
              SizedBox(height: 12),
              LinearProgressIndicator(),
            ],
          ),
          error: (error, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Invitation Link',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                userFriendlyErrorMessage(error),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ),
          data: (link) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Invitation Link',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              SelectableText(link),
              const SizedBox(height: 8),
              Text(
                'Copy this link and send to your friends.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: () => onCopy(link),
                  icon: const Icon(Icons.copy),
                  label: const Text('Copy'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EventsList extends StatelessWidget {
  const _EventsList({
    required this.groupId,
    required this.uid,
    required this.events,
    required this.formatRange,
  });

  final String groupId;
  final String uid;
  final List<Event> events;
  final String Function(DateTime start, DateTime end) formatRange;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: events.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final event = events[index];
        final name = event.name.trim().isEmpty ? '(Untitled)' : event.name.trim();
        final resolvedGroupId = event.groupId.trim().isEmpty ? groupId : event.groupId;
        return Card(
          child: ListTile(
            leading: const Icon(Icons.event),
            title: Text(name),
            subtitle: Text(formatRange(event.durationStart, event.durationEnd)),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AvailabilityPage(
                    groupId: resolvedGroupId,
                    eventId: event.id,
                    eventName: name,
                    eventStart: event.durationStart,
                    eventEnd: event.durationEnd,
                    currentUserUid: uid,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _EventsEmptyState extends StatelessWidget {
  const _EventsEmptyState({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.event_available_outlined,
              size: 56,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              'No events yet',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Create your first event for this group.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add),
              label: const Text('Create event'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EventsErrorState extends StatelessWidget {
  const _EventsErrorState({required this.message, required this.onRetry});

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
              'Couldn’t load events',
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
