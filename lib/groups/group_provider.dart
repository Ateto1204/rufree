import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'group.dart';
import 'group_invite_link.dart';
import 'group_repository.dart';

final groupProvider = StreamProvider.autoDispose.family<Group, String>((
  ref,
  groupId,
) {
  return ref.watch(groupRepositoryProvider).watchGroup(groupId: groupId);
});

final groupInviteLinkProvider = FutureProvider.autoDispose.family<String, String>(
  (ref, groupId) async {
    final group = await ref.watch(groupProvider(groupId).future);
    final inviteCode = group.inviteCode.trim().isNotEmpty
        ? group.inviteCode.trim()
        : await ref.read(groupRepositoryProvider).ensureInviteCode(
            groupId: groupId,
          );
    return buildInviteLink(groupId: group.id, inviteCode: inviteCode);
  },
);
