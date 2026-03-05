import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'group.dart';
import 'group_repository.dart';

final myGroupsProvider =
    StreamProvider.autoDispose.family<List<Group>, String>((ref, uid) {
  return ref.watch(groupRepositoryProvider).watchMyGroups(uid: uid);
});

