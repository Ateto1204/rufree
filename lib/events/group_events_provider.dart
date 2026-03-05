import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'event.dart';
import 'event_repository.dart';

final groupEventsProvider =
    StreamProvider.autoDispose.family<List<Event>, String>((ref, groupId) {
  return ref.watch(eventRepositoryProvider).watchEventsForGroup(groupId: groupId);
});

