import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import 'firestore_service.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  static const String _sessionKey = 'campuscare_auth_session';

  AppUser? _currentUser;
  AppUser? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;

  /// Returns true if Firebase is initialized and available
  bool get isFirebaseAvailable {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Clears any persisted session so each app launch starts at Sign In.
  Future<AppUser?> getStoredSession() async {
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
    if (isFirebaseAvailable) await FirebaseAuth.instance.signOut();
    return null;
  }

  /// Optional in-memory backend overrides for unit/widget testing when Firebase
  /// is not initialized. Production always uses Firebase Auth & Firestore.
  @visibleForTesting
  Future<AppUser> Function({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    String? studentOrEmployeeId,
    String? department,
  })? testSignUpHandler;

  @visibleForTesting
  Future<AppUser> Function({
    required String email,
    required String password,
  })? testSignInHandler;

  /// Validates user credentials against the database and stores session upon success.
  Future<AppUser> signIn({
    required String identifier,
    required String password,
    bool rememberSession = true,
  }) async {
    final cleanId = identifier.trim().toLowerCase();
    final cleanPass = password;

    if (cleanId.isEmpty) {
      throw Exception('Please enter your institutional email or CatSU ID.');
    }
    if (cleanPass.isEmpty) {
      throw Exception('Please enter your account password.');
    }

    final email = _emailForIdentifier(cleanId);

    if (testSignInHandler != null) {
      final user = await testSignInHandler!(email: email, password: cleanPass);
      _currentUser = user;
      return user;
    }

    if (!isFirebaseAvailable) {
      throw Exception('Authentication service is unavailable. Please try again later.');
    }

    final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email,
      password: cleanPass,
    );
    final firebaseUser = credential.user;
    if (firebaseUser == null) throw Exception('Sign in failed. Please try again.');

    final profile = await FirestoreService().getUserProfile(firebaseUser.uid);
    if (profile == null) {
      await FirebaseAuth.instance.signOut();
      throw Exception('This account has no CampusCare profile. Contact an administrator.');
    }

    _currentUser = profile;
    return profile;
  }

  Future<void> sendPasswordResetEmail(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      throw Exception('Enter your account email first.');
    }
    if (!isFirebaseAvailable) {
      throw Exception('Authentication service is unavailable. Please try again later.');
    }
    await FirebaseAuth.instance.sendPasswordResetEmail(email: cleanEmail);
  }

  /// Registers a new user account (Sign Up) and persists session upon success.
  /// Supports student, faculty, and technician self-registration.
  Future<AppUser> signUp({
    required String name,
    required String emailOrId,
    required String password,
    UserRole role = UserRole.student,
    String? studentOrEmployeeId,
    String? department,
    bool rememberSession = true,
  }) async {
    final cleanName = name.trim();
    final cleanId = emailOrId.trim().toLowerCase();
    final cleanPass = password;
    final cleanEmployeeId = studentOrEmployeeId?.trim();

    if (cleanName.isEmpty) {
      throw Exception('Please enter your full name.');
    }
    if (cleanId.isEmpty) {
      throw Exception('Please enter your institutional email or CatSU ID.');
    }
    if (cleanPass.isEmpty) {
      throw Exception('Please enter your account password.');
    }
    if (cleanPass.length < 6) {
      throw Exception('Password must be at least 6 characters.');
    }

    if (!cleanId.contains('@')) {
      throw Exception('Please register with your institutional email address.');
    }
    if (role == UserRole.admin) {
      throw Exception('Administrator accounts must be provisioned by an authorized administrator.');
    }

    final resolvedDepartment = (department != null && department.trim().isNotEmpty)
        ? department.trim()
        : (role == UserRole.technician
            ? 'CICT Physical Plant & Maintenance'
            : 'College of Information & Communications Technology (CICT)');

    if (testSignUpHandler != null) {
      final user = await testSignUpHandler!(
        name: cleanName,
        email: cleanId,
        password: cleanPass,
        role: role,
        studentOrEmployeeId:
            (cleanEmployeeId != null && cleanEmployeeId.isNotEmpty)
                ? cleanEmployeeId
                : null,
        department: resolvedDepartment,
      );
      _currentUser = user;
      return user;
    }

    if (!isFirebaseAvailable) {
      throw Exception('Authentication service is unavailable. Please try again later.');
    }

    // Create and register new account
    final now = DateTime.now();
    final email = cleanId;
    final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email,
      password: cleanPass,
    );
    final firebaseUser = credential.user;
    if (firebaseUser == null) throw Exception('Registration failed. Please try again.');

    final newUser = AppUser(
      id: firebaseUser.uid,
      name: cleanName,
      email: email,
      studentOrEmployeeId:
          (cleanEmployeeId != null && cleanEmployeeId.isNotEmpty)
              ? cleanEmployeeId
              : null,
      role: role,
      department: resolvedDepartment,
      token: '',
      createdAt: now,
    );
    try {
      await firebaseUser.updateDisplayName(cleanName);
      await FirestoreService().saveUserProfile(newUser);
      _currentUser = newUser;
      return newUser;
    } catch (_) {
      await firebaseUser.delete();
      rethrow;
    }
  }

  /// Clears user session and logs out of the application.
  Future<void> signOut() async {
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);

    if (isFirebaseAvailable) {
      try {
        await FirebaseAuth.instance.signOut();
      } catch (e) {
        debugPrint('FirebaseAuth signOut notice: $e');
      }
    }
  }

  String _emailForIdentifier(String identifier) =>
      identifier.contains('@') ? identifier : '$identifier@catsu.edu.ph';
}
