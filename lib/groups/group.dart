import 'package:cloud_firestore/cloud_firestore.dart';

/// Firestore schema (`groups/{groupId}`):
/// - `member_ids` is stored as `array<string>` so we can query membership via
///   `array-contains` and enforce access in security rules.
///   A single `users: string` field is NOT workable for membership queries/rules.
/// - `users` may optionally be kept as a derived legacy string for backward
///   compatibility, but MUST NOT be used for any logic or access control.
class Group {
  const Group({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.memberIds,
    required this.createdAt,
    this.usersLegacy,
  });

  final String id;
  final String name;
  final String ownerId;
  final List<String> memberIds;
  final DateTime? createdAt;

  /// Optional legacy field (`users: string`) for backward compatibility only.
  final String? usersLegacy;

  factory Group.fromJson(Map<String, dynamic> json, {required String id}) {
    final rawMemberIds = json['member_ids'];
    final memberIds = switch (rawMemberIds) {
      final List<dynamic> list => list.whereType<String>().toList(growable: false),
      _ => const <String>[],
    };

    final usersLegacy = json['users'];
    final createdAt = json['created_at'];
    return Group(
      id: id,
      name: (json['name'] as String?) ?? '',
      ownerId: (json['owner_id'] as String?) ?? '',
      memberIds: memberIds,
      createdAt: createdAt is Timestamp ? createdAt.toDate() : null,
      usersLegacy: usersLegacy is String ? usersLegacy : null,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'name': name,
      'owner_id': ownerId,
      'member_ids': memberIds,
      'created_at': createdAt == null ? null : Timestamp.fromDate(createdAt!),
      'users': usersLegacy,
    };
  }
}

