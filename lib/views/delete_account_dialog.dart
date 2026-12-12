import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/account_deletion_service.dart';

/// Asks the user to confirm, then deletes the account.
class DeleteAccountDialog extends StatefulWidget {
  final bool needsPassword;

  const DeleteAccountDialog({super.key, required this.needsPassword});

  @override
  State<DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<DeleteAccountDialog> {
  final _confirm = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _confirm.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AccountDeletionService().deleteAccount(password: _password.text);
      // Back to the root, which now shows the login screen.
      navigator.popUntil((route) => route.isFirst);
    } on FirebaseAuthException catch (e) {
      _fail(e.code == 'wrong-password' || e.code == 'invalid-credential'
          ? 'Wrong password.'
          : 'Could not delete the account (${e.code}).');
    } catch (_) {
      _fail('Could not finish. Check your internet and try again.');
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ready = !_busy && _confirm.text.trim() == 'DELETE';
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: const Text('Delete account?'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('This erases your account and every vault entry. '
                  'It cannot be undone.'),
              if (widget.needsPassword)
                TextField(
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password'),
                ),
              TextField(
                controller: _confirm,
                onChanged: (_) => setState(() {}),
                decoration:
                    const InputDecoration(labelText: 'Type DELETE to confirm'),
              ),
              if (_error != null)
                Text(_error!,
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.error)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: ready ? _delete : null,
            child: Text(_busy ? 'Deleting...' : 'Delete'),
          ),
        ],
      ),
    );
  }
}
