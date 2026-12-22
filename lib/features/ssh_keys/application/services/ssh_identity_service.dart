import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dartssh2/dartssh2.dart';
import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/security/credential_store.dart';
import '../../../../core/security/secret_reference_factory.dart';
import '../../../../core/utils/opaque_id.dart';
import '../../../connections/domain/repositories/connection_profiles_repository.dart';
import 'ssh_identity_secret_codec.dart';
import '../../domain/entities/ssh_identity.dart';
import '../../domain/repositories/ssh_identity_repository.dart';

class SshIdentityException implements Exception {
  const SshIdentityException(this.message);

  final String message;

  @override
  String toString() => message;
}

class SshIdentityService {
  SshIdentityService(
    this._identityRepository,
    this._profilesRepository,
    this._database,
    this._credentialStore,
    this._secretReferenceFactory, {
    SshIdentitySecretCodec? secretCodec,
  }) : _secretCodec = secretCodec ?? const SshIdentitySecretCodec();

  final SshIdentityRepository _identityRepository;
  final ConnectionProfilesRepository _profilesRepository;
  final AppDatabase _database;
  final CredentialStore _credentialStore;
  final SecretReferenceFactory _secretReferenceFactory;
  final SshIdentitySecretCodec _secretCodec;

  Future<SshIdentity> importFromPem({
    required String label,
    required String pem,
    String? passphrase,
    bool rememberPassphrase = false,
  }) async {
    if (label.trim().isEmpty) {
      throw const SshIdentityException('missing_identity_name');
    }

    late final SSHKeyPair keyPair;
    try {
      final parsed = SSHKeyPair.fromPem(pem, passphrase);
      if (parsed.isEmpty) {
        throw const SshIdentityException('key_parse_failed');
      }
      keyPair = parsed.first;
    } on SSHKeyDecryptError {
      throw const SshIdentityException('incorrect_passphrase');
    } on UnsupportedError {
      throw const SshIdentityException('invalid_key_format');
    } catch (_) {
      throw const SshIdentityException('invalid_key_format');
    }

    final publicBytes = keyPair.toPublicKey().encode();
    final fingerprint = _fingerprint(publicBytes);
    final duplicate = await _identityRepository.findByFingerprint(fingerprint);
    if (duplicate != null) {
      throw const SshIdentityException('duplicate_fingerprint');
    }

    final availability = await _credentialStore.availability();
    if (availability != CredentialStoreAvailability.available) {
      throw const SshIdentityException('import_storage_unavailable');
    }

    final normalizedPassphrase =
        rememberPassphrase && (passphrase ?? '').isNotEmpty ? passphrase : null;
    final secretReference = _secretReferenceFactory.next();
    final secretValue = _secretCodec.encode(
      privateKeyPem: pem,
      passphrase: normalizedPassphrase,
    );
    await _credentialStore.writeSecret(
      reference: secretReference,
      secretValue: secretValue,
    );

    final identity = SshIdentity(
      id: newOpaqueId('identity'),
      label: label.trim(),
      algorithm: keyPair.name,
      publicKey: '${keyPair.type} ${base64.encode(publicBytes)}',
      fingerprint: fingerprint,
      secretReference: secretReference,
      createdAt: DateTime.now().toUtc(),
    );

    try {
      await _identityRepository.save(identity);
    } catch (_) {
      await _credentialStore.deleteSecret(secretReference);
      rethrow;
    }

    return identity;
  }

  Future<void> rename({
    required String identityId,
    required String label,
  }) async {
    final current = await _identityRepository.getById(identityId);
    if (current == null) return;
    if (label.trim().isEmpty) {
      throw const SshIdentityException('missing_identity_name');
    }
    await _identityRepository.save(current.copyWith(label: label.trim()));
  }

  Future<void> delete(String identityId) async {
    final current = await _identityRepository.getById(identityId);
    if (current == null) return;
    final isUsed = await _profilesRepository.isIdentityReferenced(identityId);
    if (isUsed) {
      throw const SshIdentityException('identity_in_use');
    }

    await _identityRepository.delete(identityId);
    final secretRef = current.secretReference;
    if (secretRef != null &&
        !await _profilesRepository.isSecretReferenced(secretRef)) {
      await _database
          .into(_database.secretCleanup)
          .insertOnConflictUpdate(
            SecretCleanupCompanion.insert(
              secretRef: secretRef,
              createdAt: DateTime.now().toUtc().millisecondsSinceEpoch,
            ),
          );
    }
  }

  Future<void> reconcileSecretCleanup() async {
    final pending = await _database.select(_database.secretCleanup).get();
    for (final item in pending) {
      final stillInProfiles = await _profilesRepository.isSecretReferenced(
        item.secretRef,
      );
      if (stillInProfiles) {
        await (_database.delete(
          _database.secretCleanup,
        )..where((tbl) => tbl.secretRef.equals(item.secretRef))).go();
        continue;
      }

      final identityRefs =
          await (_database.selectOnly(_database.identities)
                ..addColumns([_database.identities.id.count()])
                ..where(_database.identities.secretRef.equals(item.secretRef)))
              .getSingle();
      final isStillInIdentities =
          (identityRefs.read(_database.identities.id.count()) ?? 0) > 0;
      if (isStillInIdentities) {
        continue;
      }

      try {
        await _credentialStore.deleteSecret(item.secretRef);
        await (_database.delete(
          _database.secretCleanup,
        )..where((tbl) => tbl.secretRef.equals(item.secretRef))).go();
      } catch (_) {
        await (_database.update(_database.secretCleanup)
              ..where((tbl) => tbl.secretRef.equals(item.secretRef)))
            .write(SecretCleanupCompanion(attempts: Value(item.attempts + 1)));
      }
    }
  }

  String _fingerprint(Uint8List publicKey) {
    final digest = sha256.convert(publicKey).bytes;
    final encoded = base64.encode(digest).replaceAll('=', '');
    return 'SHA256:$encoded';
  }
}
