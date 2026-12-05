
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image/image.dart' as img;

class ProfileService {
  ProfileService._();

  static final ProfileService instance = ProfileService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const int maxPhotoSize = 100 * 1024;

  // CURRENT USER

  User get _user {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('Please sign in again.');
    }

    return user;
  }

  // USER DOCUMENT

  DocumentReference<Map<String, dynamic>> get _userDoc {
    return _db.collection('users').doc(_user.uid);
  }

  // COMPRESS AND RESIZE IMAGE

  Uint8List compressPhoto(Uint8List bytes) {
    if (bytes.isEmpty) {
      throw Exception('The selected image is empty.');
    }

    final decoded = img.decodeImage(bytes);

    if (decoded == null) {
      throw Exception('Invalid or unsupported image format.');
    }

    final oriented = img.bakeOrientation(decoded);

    final resized = img.copyResizeCropSquare(
      oriented,
      size: 300,
      interpolation: img.Interpolation.average,
    );

    int quality = 85;

    Uint8List compressed = Uint8List.fromList(
      img.encodeJpg(
        resized,
        quality: quality,
      ),
    );

    while (compressed.length > maxPhotoSize &&
        quality > 30) {
      quality -= 5;

      compressed = Uint8List.fromList(
        img.encodeJpg(
          resized,
          quality: quality,
        ),
      );
    }

    if (compressed.length > maxPhotoSize) {
      throw Exception(
        'Photo is too large. Please select another image.',
      );
    }

    return compressed;
  }

  // SAVE PHOTO TO FIRESTORE

  Future<void> uploadPhoto(
    Uint8List bytes, {
    void Function(double)? onProgress,
  }) async {
    final doc = _userDoc;

    onProgress?.call(0.1);

    final compressed = compressPhoto(bytes);

    onProgress?.call(0.4);

    await doc.set({
      'profilePhoto': Blob(compressed),
      'photoURL': FieldValue.delete(),
      'photoUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    onProgress?.call(1.0);
  }

  // GET PROFILE PHOTO

  Future<Uint8List?> getPhoto() async {
    final snapshot = await _userDoc.get();

    final data = snapshot.data();

    if (data == null) return null;

    final photo = data['profilePhoto'];

    if (photo is Blob && photo.bytes.isNotEmpty) {
      return Uint8List.fromList(photo.bytes);
    }

    return null;
  }

  // LISTEN TO PROFILE PHOTO

  Stream<Uint8List?> watchPhoto() {
    return _userDoc.snapshots().map((snapshot) {
      final photo = snapshot.data()?['profilePhoto'];

      if (photo is Blob && photo.bytes.isNotEmpty) {
        return Uint8List.fromList(photo.bytes);
      }

      return null;
    });
  }

  // REMOVE PHOTO

  Future<void> removePhoto() async {
    await _userDoc.set({
      'profilePhoto': FieldValue.delete(),
      'photoURL': FieldValue.delete(),
      'photoUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // UPDATE DISPLAY NAME

  Future<void> updateName(String name) async {
    final user = _user;
    final cleanName = name.trim();

    if (cleanName.length < 2) {
      throw Exception(
        'Name must contain at least 2 characters.',
      );
    }

    if (cleanName.length > 60) {
      throw Exception(
        'Name must not exceed 60 characters.',
      );
    }

    if (user.displayName != cleanName) {
      await user.updateDisplayName(cleanName);
    }

    await _userDoc.set({
      'name': cleanName,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await _auth.currentUser?.reload();
  }

  // GET USER PREFERENCES

  Future<Map<String, dynamic>> getPreferences() async {
    final snapshot = await _userDoc.get();

    return snapshot.data() ?? {};
  }

  // SAVE USER PREFERENCES

  Future<void> savePreference(
    String key,
    dynamic value,
  ) async {
    const allowedKeys = {
      'defaultArea',
      'defaultBudget',
      'noPorkDefault',
      'vegDefault',
    };

    if (!allowedKeys.contains(key)) {
      throw ArgumentError('Invalid preference field.');
    }

    await _userDoc.set({
      key: value,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // PASSWORD RESET

  Future<void> resetPassword() async {
    final user = _user;
    final email = user.email;

    if (email == null || email.isEmpty) {
      throw Exception(
        'No email address is linked to this account.',
      );
    }

    final supportsPassword = user.providerData.any(
      (provider) => provider.providerId == 'password',
    );

    if (!supportsPassword) {
      throw Exception(
        'This account uses a different sign-in method.',
      );
    }

    await _auth.sendPasswordResetEmail(
      email: email.trim(),
    );
  }

  // ERROR HANDLING

  static String errorMessage(Object error) {
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'Permission denied. Check your Firestore security rules.';

        case 'unauthenticated':
          return 'Your session has expired. Please sign in again.';

        case 'unavailable':
          return 'Firebase is temporarily unavailable. Try again.';

        case 'network-request-failed':
          return 'Check your internet connection.';

        case 'too-many-requests':
          return 'Too many attempts. Please try again later.';

        case 'invalid-email':
          return 'The registered email address is invalid.';

        case 'user-not-found':
          return 'Account not found.';

        case 'user-disabled':
          return 'This account has been disabled.';

        case 'resource-exhausted':
          return 'Firestore usage limit reached.';

        case 'deadline-exceeded':
          return 'The request timed out. Please try again.';

        case 'requires-recent-login':
          return 'Please sign in again before making this change.';

        default:
          return error.message ?? 'Something went wrong.';
      }
    }

    if (error is StateError) {
      return error.message;
    }

    return error.toString().replaceFirst(
      'Exception: ',
      '',
    );
  }
}
