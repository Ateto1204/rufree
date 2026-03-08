import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/firebase_providers.dart';
import '../core/user_friendly_error.dart';
import '../core/uuid_provider.dart';
import 'group.dart';
import 'group_invite_link.dart';

final groupRepositoryProvider = Provider<GroupRepository>((ref) {
  return GroupRepository(
    firestore: ref.watch(firebaseFirestoreProvider),
    uuid: ref.watch(uuidProvider),
  );
});

class JoinGroupByLinkResult {
  const JoinGroupByLinkResult({required this.alreadyMember});

  final bool alreadyMember;
}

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

  Stream<Group> watchGroup({required String groupId}) {
    return _groups.doc(groupId).snapshots().map((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'not-found',
          message: 'Group not found',
        );
      }
      return Group.fromJson(snapshot.data()!, id: snapshot.id);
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
      'invite_code': _generateInviteCode(),
    };

    await _groups.doc(groupId).set(data);
  }

  Future<String> ensureInviteCode({required String groupId}) async {
    final docRef = _groups.doc(groupId);
    late String inviteCode;

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      if (!snapshot.exists || snapshot.data() == null) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'not-found',
          message: 'Group not found',
        );
      }

      final group = Group.fromJson(snapshot.data()!, id: snapshot.id);
      final existingCode = group.inviteCode.trim();
      if (existingCode.isNotEmpty) {
        inviteCode = existingCode;
        return;
      }

      inviteCode = _generateInviteCode();
      transaction.update(docRef, <String, Object?>{
        'invite_code': inviteCode,
      });
    });

    return inviteCode;
  }

  Future<JoinGroupByLinkResult> joinGroupByLink({
    required String link,
    required String uid,
  }) async {
    if (uid.trim().isEmpty) {
      throw const UserFacingException('You must be signed in to join a group.');
    }

    final parsedInvite = _parseInvite(link);
    final docRef = _groups.doc(parsedInvite.groupId);
    var alreadyMember = false;

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      if (!snapshot.exists || snapshot.data() == null) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'not-found',
          message: 'Group not found',
        );
      }

      final group = Group.fromJson(snapshot.data()!, id: snapshot.id);
      final storedCode = group.inviteCode.trim();
      if (storedCode.isEmpty || storedCode != parsedInvite.inviteCode) {
        throw const UserFacingException(
          'Invitation link is invalid or expired.',
        );
      }

      if (group.users.contains(uid)) {
        alreadyMember = true;
        return;
      }

      final updatedUsers = <String>{...group.users, uid}.toList(growable: false);
      transaction.update(docRef, <String, Object?>{
        'users': updatedUsers,
      });
    });

    return JoinGroupByLinkResult(alreadyMember: alreadyMember);
  }

  ParsedInvite _parseInvite(String link) {
    try {
      return parseInviteLink(link);
    } on FormatException {
      throw const UserFacingException('Invalid invitation link');
    }
  }

  String _generateInviteCode() {
    return _uuid.v4().replaceAll('-', '').substring(0, 10).toUpperCase();
  }
}
