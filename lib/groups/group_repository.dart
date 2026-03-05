import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/firebase_providers.dart';
import 'group.dart';

final uuidProvider = Provider<Uuid>((ref) => const Uuid());

final groupRepositoryProvider = Provider<GroupRepository>((ref) {
  return GroupRepository(
    firestore: ref.watch(firebaseFirestoreProvider),
    uuid: ref.watch(uuidProvider),
  );
});

class GroupRepository {
  GroupRepository({
    required FirebaseFirestore firestore,
    required Uuid uuid,
  })  : _firestore = firestore,
        _uuid = uuid;

  final FirebaseFirestore _firestore;
  final Uuid _uuid;

  CollectionReference<Map<String, dynamic>> get _groups =>
      _firestore.collection('groups');

  Stream<List<Group>> watchMyGroups({required String uid}) {
    return _groups
        .where('member_ids', arrayContains: uid)
        .snapshots()
        .map((snapshot) {
      final groups = snapshot.docs
          .map((doc) => Group.fromJson(doc.data(), id: doc.id))
          .toList(growable: false);

      groups.sort((a, b) {
        final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });

      return groups;
    });
  }

  Future<void> createGroup({required String name, required String uid}) async {
    final groupId = _uuid.v4();
    final trimmedName = name.trim();

    // NOTE: `member_ids` is the source of truth for membership. We also write a
    // derived legacy `users: string` for backward compatibility, but never use
    // it for queries/rules/logic.
    final data = <String, Object?>{
      'id': groupId,
      'name': trimmedName,
      'created_at': FieldValue.serverTimestamp(),
      'member_ids': <String>[uid],
      'owner_id': uid,
      'users': uid, // legacy/back-compat only
    };

    await _groups.doc(groupId).set(data);
  }
}
