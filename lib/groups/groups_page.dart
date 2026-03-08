import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_service.dart';
import '../core/user_friendly_error.dart';
import '../events/event_page.dart';
import 'create_group_sheet.dart';
import 'group.dart';
import 'join_group_by_link_controller.dart';
import 'my_groups_provider.dart';

class GroupsPage extends ConsumerStatefulWidget {
  const GroupsPage({super.key, required this.uid, required this.userLabel});

  final String uid;
  final String userLabel;

  @override
  ConsumerState<GroupsPage> createState() => _GroupsPageState();
}

class _GroupsPageState extends ConsumerState<GroupsPage> {
  final _inviteLinkController = TextEditingController();

  bool _signingOut = false;
  String? _signOutError;

  @override
  void dispose() {
    _inviteLinkController.dispose();
    super.dispose();
  }

  Future<void> _showCreateGroupSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => CreateGroupSheet(uid: widget.uid),
    );
  }

  Future<void> _joinByLink() async {
    FocusScope.of(context).unfocus();

    final successMessage = await ref
        .read(joinGroupByLinkControllerProvider.notifier)
        .joinGroupByLink(link: _inviteLinkController.text, uid: widget.uid);

    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();

    if (successMessage != null) {
      _inviteLinkController.clear();
      messenger.showSnackBar(SnackBar(content: Text(successMessage)));
      return;
    }

    final joinState = ref.read(joinGroupByLinkControllerProvider);
    if (joinState.hasError) {
      messenger.showSnackBar(
        SnackBar(content: Text(userFriendlyErrorMessage(joinState.error!))),
      );
    }
  }

  Future<void> _signOut() async {
    setState(() {
      _signingOut = true;
      _signOutError = null;
    });
    try {
      await AuthService().signOut();
    } catch (e) {
      setState(() => _signOutError = e.toString());
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final groupsAsync = ref.watch(myGroupsProvider(widget.uid));
    final joinState = ref.watch(joinGroupByLinkControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Groups'),
        actions: [
          if (_signingOut)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            IconButton(
              tooltip: 'Sign out',
              onPressed: _signOut,
              icon: const Icon(Icons.logout),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateGroupSheet,
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Signed in as ${widget.userLabel}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (_signOutError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _signOutError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 12),
              _JoinByLinkBar(
                controller: _inviteLinkController,
                isLoading: joinState.isLoading,
                onJoin: _joinByLink,
              ),
              const SizedBox(height: 12),
              Expanded(
                child: groupsAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, _) => _GroupsErrorState(
                    message: userFriendlyErrorMessage(error),
                    onRetry: () => ref.invalidate(myGroupsProvider(widget.uid)),
                  ),
                  data: (groups) => groups.isEmpty
                      ? _GroupsEmptyState(onCreate: _showCreateGroupSheet)
                      : _GroupsList(uid: widget.uid, groups: groups),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JoinByLinkBar extends StatelessWidget {
  const _JoinByLinkBar({
    required this.controller,
    required this.isLoading,
    required this.onJoin,
  });

  final TextEditingController controller;
  final bool isLoading;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            enabled: !isLoading,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => onJoin(),
            decoration: const InputDecoration(
              hintText: 'Paste invitation link…',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: isLoading ? null : onJoin,
          child: isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Join'),
        ),
      ],
    );
  }
}

class _GroupsList extends StatelessWidget {
  const _GroupsList({required this.uid, required this.groups});

  final String uid;
  final List<Group> groups;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: groups.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final group = groups[index];
        final name = group.name.trim().isEmpty
            ? '(Untitled)'
            : group.name.trim();
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              child: Text(
                name.characters.first.toUpperCase(),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            title: Text(name),
            subtitle: Text('${group.users.length} member(s)'),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => EventPage(
                    groupId: group.id,
                    groupName: name,
                    uid: uid,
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

class _GroupsEmptyState extends StatelessWidget {
  const _GroupsEmptyState({required this.onCreate});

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
              Icons.groups_outlined,
              size: 56,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              'No groups yet',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Create your first group to get started.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add),
              label: const Text('Create group'),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupsErrorState extends StatelessWidget {
  const _GroupsErrorState({required this.message, required this.onRetry});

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
              'Couldn’t load groups',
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
