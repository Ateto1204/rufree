import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/firebase_providers.dart';
import 'availability_time_utils.dart';
import 'period.dart';

final periodRepositoryProvider = Provider<PeriodRepository>((ref) {
  return PeriodRepository(firestore: ref.watch(firebaseFirestoreProvider));
});

class PeriodRepository {
  PeriodRepository({required FirebaseFirestore firestore})
    : _firestore = firestore;

  final FirebaseFirestore _firestore;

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

  Stream<List<PeriodTable>> watchPeriodTablesForWeek({
    required String groupId,
    required String eventId,
    required DateTime weekStart,
    required DateTime weekEnd,
  }) {
    final normalizedWeekStart = localMidnightDate(weekStart);
    final normalizedWeekEnd = localMidnightDate(weekEnd);
    final query = _periodsRef(groupId: groupId, eventId: eventId)
        .where(
          'date',
          isGreaterThanOrEqualTo: Timestamp.fromDate(normalizedWeekStart),
        )
        .where(
          'date',
          isLessThan: Timestamp.fromDate(normalizedWeekEnd),
        );

    return query.snapshots().map((snapshot) {
      final periodTables = <PeriodTable>[];
      for (final doc in snapshot.docs) {
        try {
          periodTables.add(
            PeriodTable.fromJson(
              doc.data(),
              id: doc.id,
              eventIdFromPath: eventId,
            ),
          );
        } on StateError catch (error) {
          assert(() {
            debugPrint(
              'Skipping legacy/invalid availability doc ${doc.reference.path}: $error',
            );
            return true;
          }());
        }
      }

      final sorted = [...periodTables]
        ..sort((a, b) {
          final byDate = a.date.compareTo(b.date);
          if (byDate != 0) return byDate;
          return a.userId.compareTo(b.userId);
        });

      return sorted;
    });
  }

  Future<void> toggleAvailability({
    required String groupId,
    required String eventId,
    required String userId,
    required DateTime date,
    required int hourIndex,
  }) async {
    if (hourIndex < 0 || hourIndex >= periodTableHoursPerDay) {
      throw ArgumentError.value(
        hourIndex,
        'hourIndex',
        'Must be between 0 and 23.',
      );
    }

    final normalizedDate = localMidnightDate(date);
    final periodId = periodTableDocumentId(userId: userId, date: normalizedDate);
    final docRef = _periodsRef(groupId: groupId, eventId: eventId).doc(periodId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);

      if (!snapshot.exists) {
        final availablePeriods = List<bool>.filled(periodTableHoursPerDay, false);
        availablePeriods[hourIndex] = true;
        transaction.set(docRef, <String, Object?>{
          'id': periodId,
          'event_id': eventId,
          'user_id': userId,
          'date': Timestamp.fromDate(normalizedDate),
          'available_periods': availablePeriods,
          'create_at': FieldValue.serverTimestamp(),
        });
        return;
      }

      final periodTable = PeriodTable.fromJson(
        snapshot.data()!,
        id: snapshot.id,
        eventIdFromPath: eventId,
      );
      if (periodTable.userId != userId) {
        throw StateError(
          'Availability table owner does not match the current user.',
        );
      }
      if (periodTable.eventId != eventId) {
        throw StateError(
          'Availability table event does not match the current event.',
        );
      }
      if (periodTableDocumentId(userId: userId, date: periodTable.date) !=
          periodId) {
        throw StateError(
          'Availability table date does not match its deterministic id.',
        );
      }

      final updatedPeriods = List<bool>.of(periodTable.availablePeriods);
      updatedPeriods[hourIndex] = !updatedPeriods[hourIndex];
      transaction.update(docRef, <String, Object?>{
        'available_periods': updatedPeriods,
      });
    });
  }
}
