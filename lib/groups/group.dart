import 'package:cloud_firestore/cloud_firestore.dart';

/// Firestore schema (`groups/{groupId}`):
/// - `users` is stored as `array<string>` so we can query membership via
///   `array-contains` and enforce access in security rules.
///   A single `users: string` field is NOT workable for membership queries/rules.
class Group {
  const Group({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.users,
    required this.inviteCode,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String ownerId;
  final List<String> users;
  final String inviteCode;
  final DateTime? createdAt;

  factory Group.fromJson(Map<String, dynamic> json, {required String id}) {
    final rawUsers = json['users'];
    final users = switch (rawUsers) {
      final List<dynamic> list => list.whereType<String>().toList(growable: false),
      _ => const <String>[],
    };

    final createdAt = json['created_at'];
    return Group(
      id: id,
      name: (json['name'] as String?) ?? '',
      ownerId: (json['owner_id'] as String?) ?? '',
      users: users.isNotEmpty ? users : _legacyMemberIds(json),
      inviteCode: (json['invite_code'] as String?)?.trim() ?? '',
      createdAt: createdAt is Timestamp ? createdAt.toDate() : null,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'name': name,
      'owner_id': ownerId,
      'users': users,
      'invite_code': inviteCode,
      'created_at': createdAt == null ? null : Timestamp.fromDate(createdAt!),
    };
  }
}

List<String> _legacyMemberIds(Map<String, dynamic> json) {
  // Back-compat only: previous versions stored membership under `member_ids`.
  final rawMemberIds = json['member_ids'];
  return switch (rawMemberIds) {
    final List<dynamic> list => list.whereType<String>().toList(growable: false),
    _ => const <String>[],
  };
}
