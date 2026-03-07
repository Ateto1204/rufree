import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/user_friendly_error.dart';
import 'create_period_controller.dart';
import 'week_utils.dart';

class CreatePeriodSheet extends ConsumerStatefulWidget {
  const CreatePeriodSheet({
    super.key,
    required this.groupId,
    required this.eventId,
    required this.uid,
    required this.eventStart,
    required this.eventEnd,
    required this.selectedDay,
  });

  final String groupId;
  final String eventId;
  final String uid;
  final DateTime eventStart;
  final DateTime eventEnd;

  /// The selected day comes from the week grid. The date stays locked so the
  /// created period always belongs to that column and day_key stays consistent.
  final DateTime selectedDay;

  @override
  ConsumerState<CreatePeriodSheet> createState() => _CreatePeriodSheetState();
}

class _CreatePeriodSheetState extends ConsumerState<CreatePeriodSheet> {
  final _formKey = GlobalKey<FormState>();
  final _locationController = TextEditingController();

  late final DateTime _day;

  DateTime? _start;
  DateTime? _end;
  String? _localError;

  bool get _selectedDayIntersectsEvent {
    final dayEnd = _day.add(const Duration(days: 1));
    return widget.eventStart.isBefore(dayEnd) && widget.eventEnd.isAfter(_day);
  }

  DateTime _atTime(int hour, int minute) {
    return DateTime(_day.year, _day.month, _day.day, hour, minute);
  }

  @override
  void initState() {
    super.initState();

    _day = DateTime(
      widget.selectedDay.year,
      widget.selectedDay.month,
      widget.selectedDay.day,
    );

    var suggestedStart = _atTime(9, 0);
    if (isSameLocalCalendarDate(_day, widget.eventStart) &&
        suggestedStart.isBefore(widget.eventStart)) {
      suggestedStart = widget.eventStart;
    }

    var latestEnd = _atTime(23, 59);
    if (isSameLocalCalendarDate(_day, widget.eventEnd) &&
        widget.eventEnd.isBefore(latestEnd)) {
      latestEnd = widget.eventEnd;
    }

    if (suggestedStart.isAfter(latestEnd)) {
      suggestedStart = latestEnd;
    }

    _start = DateTime(
      _day.year,
      _day.month,
      _day.day,
      suggestedStart.hour,
      suggestedStart.minute,
    );

    var suggestedEnd = _start!.add(const Duration(hours: 1));
    if (suggestedEnd.isAfter(latestEnd)) suggestedEnd = latestEnd;
    if (suggestedEnd.isBefore(_start!)) suggestedEnd = _start!;
    _end = DateTime(
      _day.year,
      _day.month,
      _day.day,
      suggestedEnd.hour,
      suggestedEnd.minute,
    );
  }

  @override
  void dispose() {
    _locationController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime value) {
    return MaterialLocalizations.of(context).formatShortDate(value);
  }

  String _formatTime24h(DateTime value) {
    final h = value.hour.toString().padLeft(2, '0');
    final m = value.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String? _validateLocal() {
    if (_start == null) return 'Start time is required.';
    if (_end == null) return 'End time is required.';
    if (_end!.isBefore(_start!)) return 'Start must be before or equal to end.';
    if (!isSameLocalCalendarDate(_start!, _end!)) {
      return 'Start and end must be on the same day.';
    }
    if (!_selectedDayIntersectsEvent) {
      return 'This day is outside the event duration.';
    }
    if (_start!.isBefore(widget.eventStart) || _end!.isAfter(widget.eventEnd)) {
      return 'Start and end must be within the event duration.';
    }

    return null;
  }

  Future<void> _pickStartTime() async {
    final current = _start ?? _atTime(9, 0);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (picked == null || !mounted) return;

    setState(() {
      _localError = null;
      _start = _atTime(picked.hour, picked.minute);
      if (_end != null && _end!.isBefore(_start!)) {
        _end = _start;
      }
    });
  }

  Future<void> _pickEndTime() async {
    final start = _start;
    if (start == null) {
      setState(() => _localError = 'Pick a start time first.');
      return;
    }

    final current = _end ?? start;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (picked == null || !mounted) return;

    setState(() {
      _localError = null;
      final nextEnd = _atTime(picked.hour, picked.minute);
      _end = nextEnd.isBefore(start) ? start : nextEnd;
    });
  }

  Future<void> _submit() async {
    setState(() => _localError = null);

    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) return;

    final localError = _validateLocal();
    if (localError != null) {
      setState(() => _localError = localError);
      return;
    }

    FocusScope.of(context).unfocus();

    await ref.read(createPeriodControllerProvider.notifier).createPeriod(
          groupId: widget.groupId,
          eventId: widget.eventId,
          uid: widget.uid,
          location: _locationController.text,
          periodStart: _start!,
          periodEnd: _end!,
          eventStart: widget.eventStart,
          eventEnd: widget.eventEnd,
        );

    final state = ref.read(createPeriodControllerProvider);
    if (state.hasError) return;

    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final createState = ref.watch(createPeriodControllerProvider);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final errorText = createState.hasError
        ? userFriendlyErrorMessage(createState.error!)
        : null;
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Add availability',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Form(
              key: _formKey,
              child: TextFormField(
                controller: _locationController,
                autofocus: true,
                textInputAction: TextInputAction.next,
                maxLength: 60,
                enabled: !createState.isLoading,
                decoration: const InputDecoration(
                  labelText: 'Location',
                  hintText: 'e.g. Office, Home, Taipei',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final location = (value ?? '').trim();
                  if (location.isEmpty) return 'Location is required.';
                  if (location.length > 60) return 'Max 60 characters.';
                  return null;
                },
              ),
            ),
            const SizedBox(height: 12),
            InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Date',
                border: OutlineInputBorder(),
              ),
              child: Text(_formatDate(_day)),
            ),
            if (!_selectedDayIntersectsEvent) ...[
              const SizedBox(height: 8),
              Text(
                'This day is outside the event duration. You can still review the form, but saving will fail for this date.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.error,
                    ),
              ),
            ],
            const SizedBox(height: 12),
            Text('Time', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: createState.isLoading ? null : _pickStartTime,
                    icon: const Icon(Icons.schedule),
                    label: Text(
                      _start == null ? 'Start' : _formatTime24h(_start!),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: createState.isLoading ? null : _pickEndTime,
                    icon: const Icon(Icons.schedule),
                    label: Text(
                      _end == null ? 'End' : _formatTime24h(_end!),
                    ),
                  ),
                ),
              ],
            ),
            if (_localError != null) ...[
              const SizedBox(height: 8),
              Text(
                _localError!,
                style: TextStyle(color: scheme.error),
              ),
            ],
            if (errorText != null) ...[
              const SizedBox(height: 8),
              Text(
                errorText,
                style: TextStyle(color: scheme.error),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: createState.isLoading ? null : _submit,
              child: createState.isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}
