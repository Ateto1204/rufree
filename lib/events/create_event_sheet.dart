import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/user_friendly_error.dart';
import 'create_event_controller.dart';

class CreateEventSheet extends ConsumerStatefulWidget {
  const CreateEventSheet({
    super.key,
    required this.groupId,
    required this.uid,
  });

  final String groupId;
  final String uid;

  @override
  ConsumerState<CreateEventSheet> createState() => _CreateEventSheetState();
}

class _CreateEventSheetState extends ConsumerState<CreateEventSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  DateTime? _start;
  DateTime? _end;
  String? _localError;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _start =
        DateTime(now.year, now.month, now.day, now.hour, (now.minute ~/ 5) * 5);
    _end = _start!.add(const Duration(hours: 1));
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<DateTime?> _pickDateTime(DateTime initial) async {
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null) return null;
    if (!mounted) return null;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return null;

    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  String _formatDateTime(DateTime value) {
    final localizations = MaterialLocalizations.of(context);
    final date = localizations.formatShortDate(value);
    final time = localizations.formatTimeOfDay(TimeOfDay.fromDateTime(value));
    return '$date $time';
  }

  String? _validateLocal() {
    if (_start == null) return 'Start date/time is required.';
    if (_end == null) return 'End date/time is required.';
    if (_end!.isBefore(_start!)) return 'Start must be before or equal to end.';
    return null;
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

    await ref.read(createEventControllerProvider.notifier).createEvent(
          groupId: widget.groupId,
          uid: widget.uid,
          name: _nameController.text,
          start: _start!,
          end: _end!,
        );

    final state = ref.read(createEventControllerProvider);
    if (state.hasError) return;

    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final createState = ref.watch(createEventControllerProvider);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    final errorText = createState.hasError
        ? userFriendlyErrorMessage(createState.error!)
        : null;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Create event',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Form(
              key: _formKey,
              child: TextFormField(
                controller: _nameController,
                autofocus: true,
                textInputAction: TextInputAction.next,
                maxLength: 60,
                decoration: const InputDecoration(
                  labelText: 'Event name',
                  hintText: 'e.g. Dinner, Meeting, Trip',
                  border: OutlineInputBorder(),
                ),
                enabled: !createState.isLoading,
                validator: (value) {
                  final name = (value ?? '').trim();
                  if (name.isEmpty) return 'Event name is required.';
                  if (name.length > 60) return 'Max 60 characters.';
                  return null;
                },
              ),
            ),
            const SizedBox(height: 12),
            Text('Duration', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: createState.isLoading
                        ? null
                        : () async {
                            final picked =
                                await _pickDateTime(_start ?? DateTime.now());
                            if (picked == null) return;
                            if (!mounted) return;
                            setState(() {
                              _start = picked;
                              if (_end != null && _end!.isBefore(_start!)) {
                                _end = _start;
                              }
                            });
                          },
                    icon: const Icon(Icons.schedule),
                    label: Text(
                      _start == null ? 'Start' : _formatDateTime(_start!),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: createState.isLoading
                        ? null
                        : () async {
                            final picked = await _pickDateTime(
                              _end ?? (_start ?? DateTime.now()),
                            );
                            if (picked == null) return;
                            if (!mounted) return;
                            setState(() => _end = picked);
                          },
                    icon: const Icon(Icons.schedule),
                    label: Text(_end == null ? 'End' : _formatDateTime(_end!)),
                  ),
                ),
              ],
            ),
            if (_localError != null) ...[
              const SizedBox(height: 8),
              Text(
                _localError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            if (errorText != null) ...[
              const SizedBox(height: 8),
              Text(
                errorText,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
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
                  : const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }
}
