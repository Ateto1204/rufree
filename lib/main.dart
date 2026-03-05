import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'auth/auth_service.dart';

const _googleClientId =
    '842202978286-6a4u9mq73183odguvp1c19e0jo7t00d5.apps.googleusercontent.com';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await GoogleSignIn.instance.initialize(clientId: _googleClientId);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(home: LoginPage());
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _auth = AuthService();
  String? _error;
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('urfree')),
      body: StreamBuilder(
        stream: _auth.authStateChanges(),
        builder: (context, snapshot) {
          final user = snapshot.data;
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (user != null) ...[
                    Text('Signed in as: ${user.email ?? user.uid}'),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _loading
                          ? null
                          : () async {
                              setState(() {
                                _loading = true;
                                _error = null;
                              });
                              try {
                                await _auth.signOut();
                              } catch (e) {
                                setState(() => _error = e.toString());
                              } finally {
                                setState(() => _loading = false);
                              }
                            },
                      child: const Text('Sign out'),
                    ),
                  ] else ...[
                    ElevatedButton(
                      onPressed: _loading
                          ? null
                          : () async {
                              setState(() {
                                _loading = true;
                                _error = null;
                              });
                              try {
                                await _auth.signInWithGoogle();
                              } catch (e) {
                                setState(() => _error = e.toString());
                              } finally {
                                setState(() => _loading = false);
                              }
                            },
                      child: const Text('Sign in with Google'),
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (_loading) const CircularProgressIndicator(),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: const TextStyle(color: Colors.red)),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
