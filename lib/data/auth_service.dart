import 'package:firebase_auth/firebase_auth.dart';

/// Who is signed in, and what the clinic lets them do.
///
/// Unit 4 drew the line between authentication and authorisation: signing in
/// proves identity, and the role decides which screens open. The clinic has
/// two roles, and the admin one is what guards the record management screen.
enum ClinicRole { patient, admin }

class ClinicUser {
  const ClinicUser({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.role,
  });

  final String uid;
  final String email;
  final String displayName;
  final ClinicRole role;

  bool get isAdmin => role == ClinicRole.admin;
}

/// Raised when sign-in or registration fails, carrying a message written for
/// the person at the screen rather than a Firebase error code.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class AuthService {
  Future<ClinicUser> signIn({required String email, required String password});

  Future<ClinicUser> register({
    required String name,
    required String email,
    required String password,
  });

  Future<void> signOut();

  String get backendLabel;
}

/// Firebase Authentication, email and password provider.
///
/// The role is decided by the email domain: an address at the clinic domain is
/// treated as staff. A production clinic would store the role in Firestore and
/// protect it with a security rule, which is noted in the report as future
/// work rather than claimed as implemented.
class FirebaseAuthService implements AuthService {
  FirebaseAuthService({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  static const String staffDomain = '@alnoorclinic.om';

  @override
  String get backendLabel => 'Firebase Authentication';

  @override
  Future<ClinicUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return _toClinicUser(credential.user!);
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_readableMessage(error));
    }
  }

  @override
  Future<ClinicUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential credential =
          await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await credential.user!.updateDisplayName(name.trim());
      return _toClinicUser(credential.user!, fallbackName: name.trim());
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_readableMessage(error));
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  ClinicUser _toClinicUser(User user, {String fallbackName = ''}) {
    final String email = user.email ?? '';
    return ClinicUser(
      uid: user.uid,
      email: email,
      displayName: user.displayName ?? fallbackName,
      role: email.toLowerCase().endsWith(staffDomain)
          ? ClinicRole.admin
          : ClinicRole.patient,
    );
  }

  /// Firebase returns codes such as wrong-password. Showing the code to a
  /// receptionist is useless, so each one is turned into a sentence.
  String _readableMessage(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-email':
        return 'That email address is not valid.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email or password is incorrect.';
      case 'email-already-in-use':
        return 'An account already exists for that email.';
      case 'weak-password':
        return 'Choose a longer password.';
      case 'too-many-requests':
        return 'Too many attempts. Try again in a few minutes.';
      case 'network-request-failed':
        return 'No connection to the clinic server.';
      default:
        return 'Sign-in failed. Please try again.';
    }
  }
}

/// Offline stand-in used by the tests and by a first run made before the
/// Firebase project exists.
///
/// It behaves like the real service in the ways the screens depend on: a
/// duplicate registration is refused, a wrong password for a known account is
/// refused, and the clinic domain still decides the role. Accounts live in a
/// map and disappear when the app closes.
class LocalAuthService implements AuthService {
  final Map<String, _LocalAccount> _accounts = <String, _LocalAccount>{};

  @override
  String get backendLabel => 'Local sign-in (development only)';

  @override
  Future<ClinicUser> signIn({
    required String email,
    required String password,
  }) async {
    final String key = email.trim().toLowerCase();
    final _LocalAccount? account = _accounts[key];
    if (account != null && account.password != password) {
      throw const AuthFailure('Email or password is incorrect.');
    }
    return _user(key, account?.name ?? '');
  }

  @override
  Future<ClinicUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final String key = email.trim().toLowerCase();
    if (_accounts.containsKey(key)) {
      throw const AuthFailure('An account already exists for that email.');
    }
    _accounts[key] = _LocalAccount(name: name.trim(), password: password);
    return _user(key, name.trim());
  }

  @override
  Future<void> signOut() async {}

  ClinicUser _user(String email, String name) {
    return ClinicUser(
      uid: 'local-${email.hashCode.abs()}',
      email: email,
      displayName: name,
      role: email.endsWith(FirebaseAuthService.staffDomain)
          ? ClinicRole.admin
          : ClinicRole.patient,
    );
  }
}

class _LocalAccount {
  const _LocalAccount({required this.name, required this.password});

  final String name;
  final String password;
}
