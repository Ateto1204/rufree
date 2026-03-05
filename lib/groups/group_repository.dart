import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/firebase_providers.dart';
import '../core/uuid_provider.dart';
import 'group.dart';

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
        .where('users', arrayContains: uid)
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

    // NOTE: `users: array<string>` is the source of truth for membership.
    // A single `users: string` is not queryable/secure for membership.
    final data = <String, Object?>{
      'id': groupId,
      'name': trimmedName,
      'created_at': FieldValue.serverTimestamp(),
      'users': <String>[uid],
      'owner_id': uid,
    };

    await _groups.doc(groupId).set(data);
  }
}
