import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/firebase_providers.dart';
import '../core/uuid_provider.dart';
import 'event.dart';

final eventRepositoryProvider = Provider<EventRepository>((ref) {
  return EventRepository(
    firestore: ref.watch(firebaseFirestoreProvider),
    uuid: ref.watch(uuidProvider),
  );
});

class EventRepository {
  EventRepository({
    required FirebaseFirestore firestore,
    required Uuid uuid,
  })  : _firestore = firestore,
        _uuid = uuid;

  final FirebaseFirestore _firestore;
  final Uuid _uuid;

  CollectionReference<Map<String, dynamic>> _eventsRef(String groupId) {
    return _firestore.collection('groups').doc(groupId).collection('events');
  }

  Stream<List<Event>> watchEventsForGroup({required String groupId}) {
    return _eventsRef(groupId)
        .orderBy('duration_start')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => Event.fromJson(doc.data(), id: doc.id))
          .toList(growable: false);
    });
  }

  Future<void> createEvent({
    required String groupId,
    required String uid,
    required String name,
    required DateTime start,
    required DateTime end,
  }) async {
    final eventId = _uuid.v4();
    final trimmedName = name.trim();

    final data = <String, Object?>{
      'id': eventId,
      'name': trimmedName,
      'duration_start': Timestamp.fromDate(start),
      'duration_end': Timestamp.fromDate(end),
      'group_id': groupId,
      'created_at': FieldValue.serverTimestamp(),
      'created_by': uid,
    };

    await _eventsRef(groupId).doc(eventId).set(data);
  }
}

