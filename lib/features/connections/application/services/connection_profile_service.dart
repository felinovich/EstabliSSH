import '../../../../core/database/app_database.dart';
import '../../../../core/security/credential_store.dart';
import '../../../../core/security/secret_reference_factory.dart';
import '../../../../core/utils/opaque_id.dart';

import 'package:drift/drift.dart';

import '../../domain/entities/connection_profile.dart';
import '../../domain/repositories/connection_profiles_repository.dart';
import '../validation/profile_input_validator.dart';

class ProfileValidationException implements Exception {
  const ProfileValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class SaveConnectionProfileInput {
  const SaveConnectionProfileInput({
    this.id,
    required this.alias,
    required this.host,
    required this.port,
    required this.username,
    required this.authenticationKind,
    required this.identityId,
    required this.initialPath,
    required this.rememberPassword,
    this.password,
  });

  final String? id;
  final String alias;
  final String host;
  final int port;
  final String username;
  final AuthenticationKind authenticationKind;
  final String? identityId;
  final String? initialPath;
  final bool rememberPassword;
  final String? password;
}

class ConnectionProfileService {
  ConnectionProfileService(
    this._repository,
    this._database,
    this._credentialStore,
    this._secretReferenceFactory, {
    ProfileInputValidator? validator,
  }) : _validator = validator ?? const ProfileInputValidator();

  final ConnectionProfilesRepository _repository;
  final AppDatabase _database;
  final CredentialStore _credentialStore;
  final SecretReferenceFactory _secretReferenceFactory;
  final ProfileInputValidator _validator;

  Future<void> save(SaveConnectionProfileInput input) async {
    _validate(input);

    final existing = input.id == null
        ? null
        : await _repository.getById(input.id!);
    final profileId = input.id ?? newOpaqueId('profile');
    final existingSecretRef = existing?.secretReference;

    String? newSecretRef;
    String? resultingSecretRef;

    if (input.authenticationKind == AuthenticationKind.password &&
        input.rememberPassword) {
      final availability = await _credentialStore.availability();
      if (availability != CredentialStoreAvailability.available) {
        throw const ProfileValidationException('storage_unavailable');
      }

      if ((input.password ?? '').isNotEmpty) {
        newSecretRef = _secretReferenceFactory.next();
        await _credentialStore.writeSecret(
          reference: newSecretRef,
          secretValue: input.password!,
        );
        resultingSecretRef = newSecretRef;
      } else {
        resultingSecretRef = existingSecretRef;
      }
    } else {
      resultingSecretRef = null;
    }

    final profile = ConnectionProfile(
      id: profileId,
      alias: input.alias.trim(),
      host: input.host.trim(),
      port: input.port,
      username: input.username.trim(),
      authenticationKind: input.authenticationKind,
      identityId: input.authenticationKind == AuthenticationKind.key
          ? input.identityId
          : null,
      secretReference: resultingSecretRef,
      initialPath: input.initialPath?.trim().isEmpty == true
          ? null
          : input.initialPath?.trim(),
      updatedAt: DateTime.now().toUtc(),
    );

    try {
      await _repository.save(profile);
    } catch (error) {
      if (newSecretRef != null) {
        await _credentialStore.deleteSecret(newSecretRef);
      }
      rethrow;
    }

    if (existingSecretRef != null &&
        existingSecretRef != resultingSecretRef &&
        !await _repository.isSecretReferenced(existingSecretRef)) {
      await _enqueueSecretCleanup(existingSecretRef);
    }
  }

  Future<void> delete(String id) async {
    final existing = await _repository.getById(id);
    if (existing == null) return;
    await _repository.delete(id);
    final secretRef = existing.secretReference;
    if (secretRef != null && !await _repository.isSecretReferenced(secretRef)) {
      await _enqueueSecretCleanup(secretRef);
    }
  }

  Future<void> reconcileSecretCleanup() async {
    final pending = await _database.select(_database.secretCleanup).get();
    for (final item in pending) {
      final isStillUsed = await _repository.isSecretReferenced(item.secretRef);
      if (isStillUsed) {
        await (_database.delete(
          _database.secretCleanup,
        )..where((tbl) => tbl.secretRef.equals(item.secretRef))).go();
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

  void _validate(SaveConnectionProfileInput input) {
    final aliasError = _validator.validateAlias(input.alias);
    if (aliasError != null) throw ProfileValidationException(aliasError);
    final hostError = _validator.validateHost(input.host);
    if (hostError != null) throw ProfileValidationException(hostError);
    final portError = _validator.validatePort(input.port.toString());
    if (portError != null) throw ProfileValidationException(portError);
    final userError = _validator.validateUsername(input.username);
    if (userError != null) throw ProfileValidationException(userError);
    final pathError = _validator.validateInitialPath(input.initialPath ?? '');
    if (pathError != null) throw ProfileValidationException(pathError);
    final authError = _validator.validateAuthenticationConsistency(
      authKind: input.authenticationKind,
      identityId: input.identityId,
      wantsStoredPassword: input.rememberPassword,
    );
    if (authError != null) throw ProfileValidationException(authError);
  }

  Future<void> _enqueueSecretCleanup(String reference) async {
    await _database
        .into(_database.secretCleanup)
        .insertOnConflictUpdate(
          SecretCleanupCompanion.insert(
            secretRef: reference,
            createdAt: DateTime.now().toUtc().millisecondsSinceEpoch,
          ),
        );
  }
}
