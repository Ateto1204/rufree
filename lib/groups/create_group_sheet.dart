import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/user_friendly_error.dart';
import 'create_group_controller.dart';

class CreateGroupSheet extends ConsumerStatefulWidget {
  const CreateGroupSheet({super.key, required this.uid});

  final String uid;

  @override
  ConsumerState<CreateGroupSheet> createState() => _CreateGroupSheetState();
}

class _CreateGroupSheetState extends ConsumerState<CreateGroupSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) return;

    FocusScope.of(context).unfocus();

    await ref
        .read(createGroupControllerProvider.notifier)
        .createGroup(name: _nameController.text, uid: widget.uid);

    final state = ref.read(createGroupControllerProvider);
    if (state.hasError) return;

    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final createState = ref.watch(createGroupControllerProvider);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    final errorText = createState.hasError
        ? userFriendlyErrorMessage(createState.error!, "B1")
        : null;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Create group', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Form(
            key: _formKey,
            child: TextFormField(
              controller: _nameController,
              autofocus: true,
              textInputAction: TextInputAction.done,
              maxLength: 40,
              decoration: const InputDecoration(
                labelText: 'Group name',
                hintText: 'e.g. Family, Trip, Team',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final name = (value ?? '').trim();
                if (name.isEmpty) return 'Group name is required.';
                if (name.length > 40) return 'Max 40 characters.';
                return null;
              },
              onFieldSubmitted: (_) => _submit(),
              enabled: !createState.isLoading,
            ),
          ),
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
    );
  }
}
