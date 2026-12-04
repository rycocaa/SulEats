import 'package:cloud_firestore/cloud_firestore.dart';

class SubmissionException implements Exception {
  final String message;

  const SubmissionException(this.message);

  static String messageFor(Object error, {required String fallback}) {
    if (error is SubmissionException) return error.message;
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'Your account does not have permission for this action.';
        case 'unauthenticated':
          return 'Sign in to submit.';
        case 'unavailable':
        case 'deadline-exceeded':
          return 'Could not reach the server. Check your connection and retry.';
      }
    }
    return fallback;
  }
}
