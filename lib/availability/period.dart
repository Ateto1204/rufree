import 'package:cloud_firestore/cloud_firestore.dart';

import 'availability_time_utils.dart';
import 'week_utils.dart';

/// Firestore schema (periods under an event):
/// `groups/{groupId}/events/{eventId}/periods/{periodId}`
/// - `id`: string (uuid, equals docId)
/// - `event_id`: string (uuid, equals parent {eventId})
/// - `user_id`: string (uid)
/// - `period_start`: Timestamp
/// - `period_end`: Timestamp
///   - Constraint: `period_start` and `period_end` must be on the same local
///     calendar day (no overnight periods). The UI enforces this.
/// - `created_at`: Timestamp (serverTimestamp)
/// - `day_key`: string ("YYYY-MM-DD", derived from period_start in local time)
class Period {
  const Period({
    required this.id,
    required this.eventId,
    required this.userId,
    required this.periodStart,
    required this.periodEnd,
    required this.createdAt,
    required this.dayKey,
  });

  final String id;
  final String eventId;
  final String userId;
  final DateTime periodStart;
  final DateTime periodEnd;
  final DateTime? createdAt;
  final String dayKey;

  factory Period.fromJson(
    Map<String, dynamic> json, {
    required String id,
    required String eventIdFromPath,
  }) {
    final start = json['period_start'];
    final end = json['period_end'];
    if (start is! Timestamp || end is! Timestamp) {
      throw StateError('Period is missing period_start/period_end timestamps.');
    }

    final createdAt = json['created_at'];
    final rawEventId = json['event_id'];
    final rawDayKey = json['day_key'];
    final localStart = normalizeFirestoreDateTime(start.toDate());
    final localEnd = normalizeFirestoreDateTime(end.toDate());
    final computedDayKey = dayKeyFromLocalDate(localStart);
    return Period(
      id: id,
      eventId: rawEventId is String && rawEventId.isNotEmpty
          ? rawEventId
          : eventIdFromPath,
      userId: (json['user_id'] as String?) ?? '',
      periodStart: localStart,
      periodEnd: localEnd,
      createdAt: createdAt is Timestamp
          ? normalizeFirestoreDateTime(createdAt.toDate())
          : null,
      dayKey: rawDayKey is String && rawDayKey.isNotEmpty
          ? rawDayKey
          : computedDayKey,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'event_id': eventId,
      'user_id': userId,
      'period_start': Timestamp.fromDate(periodStart),
      'period_end': Timestamp.fromDate(periodEnd),
      'created_at': createdAt == null ? null : Timestamp.fromDate(createdAt!),
      'day_key': dayKey,
    };
  }
}
