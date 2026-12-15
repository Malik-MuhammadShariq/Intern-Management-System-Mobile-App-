import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Handles everything related to Firebase Authentication.
///
/// The UI never talks to [FirebaseAuth] directly — it goes through this
/// service, which keeps auth logic in one easy-to-find place.
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Emits the currently signed-in user on every sign-in / sign-out.
  ///
  /// `null` means "signed out". The app listens to this stream to decide
  /// which screen to show (login vs. dashboard).
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// The currently signed-in user, or `null` if signed out.
  User? get currentUser => _auth.currentUser;

  /// Signs in an existing email/password user.
  ///
  /// Throws a [FirebaseAuthException] if the credentials are wrong — the
  /// calling screen is responsible for catching it and showing a message.
  Future<UserCredential> signIn(String email, String password) {
    return _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  /// Creates a new account and stores its profile in the `users` collection.
  ///
  /// In this app only the admin creates accounts (through
  /// `FirestoreService.addIntern`), so [role] is normally `'intern'`.
  Future<UserCredential> signUp(
    String email,
    String password,
    String name,
    String role,
  ) async {
    // 1. Create the email/password account in Firebase Authentication.
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    // 2. Save the profile document so we can store the role and name.
    final user = credential.user;
    if (user != null) {
      await _firestore.collection('users').doc(user.uid).set({
        'id': user.uid,
        'name': name.trim(),
        'email': email.trim(),
        'role': role,
        'progressPercentage': 0,
      });
    }

    return credential;
  }

  /// Signs the current user out.
  Future<void> signOut() => _auth.signOut();
}
