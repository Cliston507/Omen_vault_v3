import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:omen_vault_v3/services/auth_service.dart';
import 'package:omen_vault_v3/views/delete_account_dialog.dart';
import 'package:omen_vault_v3/views/recovery_phrase_view.dart';
import 'package:provider/provider.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<User?>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Email: ${user?.email ?? 'Anonymous'}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 32),
            if (!kIsWeb && user != null) ...[
              OutlinedButton.icon(
                icon: const Icon(Icons.key),
                label: const Text('Recovery phrase'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) =>
                          RecoveryPhraseView(userId: user.uid)),
                ),
              ),
              const SizedBox(height: 16),
            ],
            ElevatedButton(
              onPressed: () {
                Provider.of<AuthService>(context, listen: false).signOut();
              },
              child: const Text('Logout'),
            ),
            if (user != null) ...[
              const SizedBox(height: 32),
              TextButton(
                style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error),
                onPressed: () => showDialog<void>(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) =>
                      DeleteAccountDialog(needsPassword: !user.isAnonymous),
                ),
                child: const Text('Delete account'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
