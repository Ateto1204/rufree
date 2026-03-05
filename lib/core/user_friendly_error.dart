import 'package:cloud_firestore/cloud_firestore.dart';

class UserFacingException implements Exception {
  const UserFacingException(this.message);
  final String message;

  @override
  String toString() => message;
}

String userFriendlyErrorMessage(Object error, String msg) {
  if (error is UserFacingException) return error.message;

  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return '$msg You don’t have permission to access Groups yet. Please make sure Firestore rules are deployed, then try again.';
      case 'unavailable':
        return '$msg Firestore is currently unavailable. Please check your network connection and try again.';
      default:
        return '$msg Firestore error (${error.code}). Please try again.';
    }
  }

  return 'Something went wrong. Please try again.';
}
