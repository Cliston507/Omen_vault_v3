import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../helpers/db_helper.dart';
import 'omen_vault_key_recovery_service.dart';
import 'sync_service.dart';

/// Permanently deletes the signed-in account: cloud entries, profile document,
/// sign-in record, and this account's data on this phone.
class AccountDeletionService {
  Future<void> deleteAccount({String? password}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('No signed-in user.');
    final uid = user.uid;

    // Prove it is really the owner BEFORE anything is erased.
    if (!user.isAnonymous) {
      await user.reauthenticateWithCredential(EmailAuthProvider.credential(
        email: user.email!,
        password: password ?? '',
      ));
    }

    // Stop uploads so nothing is written back while we delete.
    await SyncService.instance.pause();
    try {
      final db = FirebaseFirestore.instance;
      const server = GetOptions(source: Source.server); // fails if offline
      final profile = db.collection('users').doc(uid);
      final cloudKeyId =
          (await profile.get(server)).data()?['vaultKeyId'] as String?;

      final entries = db
          .collection('vault_entries')
          .where('ownerId', isEqualTo: uid)
          .limit(400);
      while (true) {
        final snap = await entries.get(server);
        if (snap.docs.isEmpty) break;
        final batch = db.batch();
        for (final doc in snap.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }
      await profile.delete();
      await user.delete();

      if (!kIsWeb) await _wipeLocal(uid, cloudKeyId);
    } finally {
      SyncService.instance.resume();
    }
  }

  Future<void> _wipeLocal(String uid, String? cloudKeyId) async {
    final local = await DBHelper().database;
    await local.transaction((txn) async {
      await txn
          .delete('vault_entries', where: 'ownerId = ?', whereArgs: [uid]);
      await txn
          .delete('mutation_queue', where: 'ownerId = ?', whereArgs: [uid]);
    });

    // The stored key is per phone, not per account: remove it only if it is
    // this account's key.
    final key = await OmenVaultKeyRecoveryService().getActiveMasterKey();
    if (key != null &&
        cloudKeyId != null &&
        await OmenVaultKeyRecoveryService.keyId(key) == cloudKeyId) {
      const storage = FlutterSecureStorage();
      await storage.delete(
          key: OmenVaultKeyRecoveryService.masterKeyStorageKey);
      await storage.delete(
          key: OmenVaultKeyRecoveryService.backupVerifiedStorageKey);
    }
  }
}
