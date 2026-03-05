import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/firebase_providers.dart';
import '../groups/groups_page.dart';
import 'sign_in_page.dart';

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authAsync = ref.watch(authStateChangesProvider);

    return authAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => SignInPage(initialErrorText: error.toString()),
      data: (user) {
        if (user == null) return const SignInPage();
        return GroupsPage(
          uid: user.uid,
          userLabel: user.email ?? user.uid,
        );
      },
    );
  }
}

