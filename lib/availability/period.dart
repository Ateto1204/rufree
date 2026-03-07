import 'package:cloud_firestore/cloud_firestore.dart';

import 'availability_time_utils.dart';
import 'week_utils.dart';

const periodTableHoursPerDay = 24;

/// Firestore schema (period tables under an event):
/// `groups/{groupId}/events/{eventId}/periods/{periodId}`
///
/// NEW table-per-day schema:
/// - `id`: string (doc id, deterministic `{userId}_{yyyyMMdd}`)
/// - `event_id`: string
/// - `user_id`: string
/// - `date`: Timestamp at local midnight for that calendar date
/// - `available_periods`: `List<bool>` with exactly 24 entries
/// - `create_at`: Timestamp (serverTimestamp)
///
/// Each document represents ONE user's availability table for ONE date.
/// Old interval-based period docs are intentionally ignored by the repository;
/// there is no data migration in this change.
class PeriodTable {
  const PeriodTable({
    required this.id,
    required this.eventId,
    required this.userId,
    required this.date,
    required this.availablePeriods,
    required this.createdAt,
  });

  final String id;
  final String eventId;
  final String userId;
  final DateTime date;
  final List<bool> availablePeriods;
  final DateTime? createdAt;

  String get dateKey => dayKeyFromLocalDate(date);

  factory PeriodTable.fromJson(
    Map<String, dynamic> json, {
    required String id,
    required String eventIdFromPath,
  }) {
    final date = json['date'];
    if (date is! Timestamp) {
      throw StateError('Period table is missing a date timestamp.');
    }

    final rawAvailablePeriods = json['available_periods'];
    if (rawAvailablePeriods is! List ||
        rawAvailablePeriods.length != periodTableHoursPerDay) {
      throw StateError(
        'Period table must contain a 24-entry available_periods array.',
      );
    }

    final availablePeriods = List<bool>.generate(periodTableHoursPerDay, (
      index,
    ) {
      final value = rawAvailablePeriods[index];
      if (value is! bool) {
        throw StateError(
          'Period table available_periods must only contain booleans.',
        );
      }
      return value;
    }, growable: false);

    final createdAt = json['create_at'];
    final rawEventId = json['event_id'];
    return PeriodTable(
      id: id,
      eventId: rawEventId is String && rawEventId.isNotEmpty
          ? rawEventId
          : eventIdFromPath,
      userId: (json['user_id'] as String?) ?? '',
      date: localMidnightDate(date.toDate()),
      availablePeriods: List<bool>.unmodifiable(availablePeriods),
      createdAt: createdAt is Timestamp
          ? normalizeFirestoreDateTime(createdAt.toDate())
          : null,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'event_id': eventId,
      'user_id': userId,
      'date': Timestamp.fromDate(localMidnightDate(date)),
      'available_periods': availablePeriods,
      'create_at': createdAt == null ? null : Timestamp.fromDate(createdAt!),
    };
  }
}
