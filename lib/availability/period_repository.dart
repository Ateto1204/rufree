import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/firebase_providers.dart';
import '../core/uuid_provider.dart';
import 'period.dart';
import 'week_utils.dart';

final periodRepositoryProvider = Provider<PeriodRepository>((ref) {
  return PeriodRepository(
    firestore: ref.watch(firebaseFirestoreProvider),
    uuid: ref.watch(uuidProvider),
  );
});

class PeriodRepository {
  PeriodRepository({
    required FirebaseFirestore firestore,
    required Uuid uuid,
  })  : _firestore = firestore,
        _uuid = uuid;

  final FirebaseFirestore _firestore;
  final Uuid _uuid;

  CollectionReference<Map<String, dynamic>> _periodsRef({
    required String groupId,
    required String eventId,
  }) {
    return _firestore
        .collection('groups')
        .doc(groupId)
        .collection('events')
        .doc(eventId)
        .collection('periods');
  }

  Stream<List<Period>> watchPeriodsForEventWeek({
    required String groupId,
    required String eventId,
    required DateTime weekStart,
  }) {
    final dayKeys = List<String>.generate(
      7,
      (i) => dayKeyFromLocalDate(weekStart.add(Duration(days: i))),
      growable: false,
    );

    // We fetch by `day_key` (an equality/whereIn filter) to avoid composite
    // index requirements from overlap queries like:
    //   period_start < weekEnd AND period_end > weekStart
    //
    // Single-field indexes cover this query.
    final query = _periodsRef(groupId: groupId, eventId: eventId).where(
      'day_key',
      whereIn: dayKeys,
    );

    return query.snapshots().map((snapshot) {
      final periods = snapshot.docs
          .map(
            (doc) => Period.fromJson(
              doc.data(),
              id: doc.id,
              eventIdFromPath: eventId,
            ),
          )
          .toList(growable: false);

      final sorted = [...periods]..sort((a, b) {
        final byStart = a.periodStart.compareTo(b.periodStart);
        if (byStart != 0) return byStart;
        return a.periodEnd.compareTo(b.periodEnd);
      });

      return sorted;
    });
  }

  Future<bool> hasOverlappingPeriodForUserOnDay({
    required String groupId,
    required String eventId,
    required String uid,
    required String dayKey,
    required DateTime start,
    required DateTime end,
  }) async {
    final snapshot = await _periodsRef(groupId: groupId, eventId: eventId)
        .where('day_key', isEqualTo: dayKey)
        .get();

    for (final doc in snapshot.docs) {
      final period = Period.fromJson(
        doc.data(),
        id: doc.id,
        eventIdFromPath: eventId,
      );
      if (period.userId != uid) continue;
      final overlaps =
          period.periodStart.isBefore(end) && period.periodEnd.isAfter(start);
      if (overlaps) return true;
    }
    return false;
  }

  Future<void> createPeriod({
    required String groupId,
    required String eventId,
    required String uid,
    required String location,
    required DateTime start,
    required DateTime end,
  }) async {
    final periodId = _uuid.v4();
    final trimmedLocation = location.trim();
    final dayKey = dayKeyFromLocalDate(start);

    final data = <String, Object?>{
      'id': periodId,
      'event_id': eventId,
      'location': trimmedLocation,
      'user_id': uid,
      'period_start': Timestamp.fromDate(start),
      'period_end': Timestamp.fromDate(end),
      'created_at': FieldValue.serverTimestamp(),
      'day_key': dayKey,
    };

    await _periodsRef(groupId: groupId, eventId: eventId)
        .doc(periodId)
        .set(data);
  }
}
