import 'package:firebase_auth/firebase_auth.dart';

class ResidentAccount {
  const ResidentAccount({required this.id, required this.email});
  final String id;
  final String email;
}

/// Small boundary so the screens can be tested without a live Firebase account.
abstract class ResidentAuth {
  Stream<ResidentAccount?> authStateChanges();
  Future<void> signIn(String email, String password);
  Future<void> register(String email, String password);
  Future<void> signOut();
  Future<void> resetPassword(String email);
}

class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;
}

String authErrorMessage(String code) => switch (code) {
  'invalid-credential' ||
  'invalid-login-credentials' ||
  'wrong-password' ||
  'user-not-found' => 'Check your email and password and try again.',
  'invalid-email' => 'Enter a valid email address.',
  'email-already-in-use' =>
    'Unable to create this account. Try signing in instead.',
  'weak-password' || 'password-does-not-meet-requirements' =>
    'Choose a stronger password that meets the account requirements.',
  'network-request-failed' => 'Check your internet connection and try again.',
  'too-many-requests' =>
    'Too many attempts. Please wait a little and try again.',
  'operation-not-allowed' || 'configuration-not-found' =>
    'Account sign-in is not available yet. Please use practice mode for now.',
  'user-disabled' =>
    'This account is unavailable. Please contact the project administrator.',
  _ => 'Unable to complete this action. Please try again.',
};

class FirebaseResidentAuth implements ResidentAuth {
  FirebaseResidentAuth({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;
  final FirebaseAuth _auth;

  @override
  Stream<ResidentAccount?> authStateChanges() => _auth.authStateChanges().map(
    (user) => user == null
        ? null
        : ResidentAccount(id: user.uid, email: user.email ?? ''),
  );

  Future<void> _perform(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(authErrorMessage(error.code));
    } catch (_) {
      throw const AuthFailure(
        'Unable to complete this action. Please try again.',
      );
    }
  }

  @override
  Future<void> signIn(String email, String password) => _perform(() async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  });

  @override
  Future<void> register(String email, String password) => _perform(() async {
    await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  });

  @override
  Future<void> resetPassword(String email) => _perform(() async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (error) {
      if (error.code != 'user-not-found') rethrow;
    }
  });

  @override
  Future<void> signOut() => _perform(_auth.signOut);
}
