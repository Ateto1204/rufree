import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<UserCredential> signInWithGoogle() async {
    // v7+ 必須先 initialize
    await GoogleSignIn.instance.initialize();

    // v7+ 用 authenticate() 取代 signIn()
    final result = await GoogleSignIn.instance.authenticate(
      scopeHint: const ['email'],
    );

    // 取得 Google OAuth token
    final idToken = result.authentication.idToken;

    if (idToken == null) {
      throw StateError('Missing Google ID token');
    }

    final credential = GoogleAuthProvider.credential(idToken: idToken);

    return _auth.signInWithCredential(credential);
  }

  Future<void> signOut() async {
    await _auth.signOut();
    // v7+ 也有對應的 sign out event；簡單做法是直接 disconnect
    await GoogleSignIn.instance.disconnect();
  }

  Stream<User?> authStateChanges() => _auth.authStateChanges();
}
