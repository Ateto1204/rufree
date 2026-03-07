import 'package:cloud_firestore/cloud_firestore.dart';

import '../availability/availability_time_utils.dart';

/// Firestore schema (subcollection storage):
/// `groups/{groupId}/events/{eventId}`
/// - `id`: string (uuid, equals docId)
/// - `name`: string
/// - `duration_start`: Timestamp
/// - `duration_end`: Timestamp
/// - `group_id`: string (equals parent {groupId})
/// - `created_at`: Timestamp
/// - `created_by`: string (uid)
class Event {
  const Event({
    required this.id,
    required this.groupId,
    required this.name,
    required this.durationStart,
    required this.durationEnd,
    required this.createdBy,
    required this.createdAt,
  });

  final String id;
  final String groupId;
  final String name;
  final DateTime durationStart;
  final DateTime durationEnd;
  final String createdBy;
  final DateTime? createdAt;

  factory Event.fromJson(Map<String, dynamic> json, {required String id}) {
    final start = json['duration_start'];
    final end = json['duration_end'];
    if (start is! Timestamp || end is! Timestamp) {
      throw StateError('Event is missing duration_start/duration_end timestamps.');
    }

    final createdAt = json['created_at'];
    return Event(
      id: id,
      groupId: (json['group_id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      durationStart: normalizeFirestoreDateTime(start.toDate()),
      durationEnd: normalizeFirestoreDateTime(end.toDate()),
      createdBy: (json['created_by'] as String?) ?? '',
      createdAt: createdAt is Timestamp
          ? normalizeFirestoreDateTime(createdAt.toDate())
          : null,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'group_id': groupId,
      'name': name,
      'duration_start': Timestamp.fromDate(durationStart),
      'duration_end': Timestamp.fromDate(durationEnd),
      'created_by': createdBy,
      'created_at': createdAt == null ? null : Timestamp.fromDate(createdAt!),
    };
  }
}
