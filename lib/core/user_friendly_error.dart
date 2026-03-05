import 'package:cloud_firestore/cloud_firestore.dart';

class UserFacingException implements Exception {
  const UserFacingException(this.message);
  final String message;

  @override
  String toString() => message;
}

String userFriendlyErrorMessage(Object error) {
  if (error is UserFacingException) return error.message;

  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return 'You don’t have permission to access this content. Please make sure Firestore rules are deployed, then try again.';
      case 'unavailable':
        return 'Firestore is currently unavailable. Please check your network connection and try again.';
      case 'failed-precondition':
        return 'This operation requires an additional Firestore index (or the backend is not ready). Please check the debug console for an index creation link, then try again.';
      case 'not-found':
        return 'The requested resource was not found.';
      default:
        return 'Firestore error (${error.code}). Please try again.';
    }
  }

  return 'Something went wrong. Please try again.';
}
