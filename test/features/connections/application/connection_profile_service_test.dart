import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:establissh/core/database/app_database.dart';
import 'package:establissh/core/security/flutter_secure_credential_store.dart';
import 'package:establissh/core/security/secret_reference_factory.dart';
import 'package:establissh/features/connections/application/services/connection_profile_service.dart';
import 'package:establissh/features/connections/data/repositories/drift_connection_profiles_repository.dart';
import 'package:establissh/features/connections/domain/entities/connection_profile.dart';

void main() {
  late AppDatabase database;
  late InMemoryCredentialStore credentialStore;
  late DriftConnectionProfilesRepository repository;
  late ConnectionProfileService service;

  setUp(() {
    database = AppDatabase(executor: NativeDatabase.memory());
    credentialStore = InMemoryCredentialStore();
    repository = DriftConnectionProfilesRepository(database);
    service = ConnectionProfileService(
      repository,
      database,
      credentialStore,
      const SecretReferenceFactory(),
    );
  });

  tearDown(() async {
    await database.close();
  });

  test('guarda perfil con contraseña recordada y referencia opaca', () async {
    await service.save(
      const SaveConnectionProfileInput(
        alias: 'Prod',
        host: 'prod.example.com',
        port: 22,
        username: 'admin',
        authenticationKind: AuthenticationKind.password,
        identityId: null,
        initialPath: '/srv',
        rememberPassword: true,
        password: 'secret-123',
      ),
    );

    final profiles = await repository.watchProfiles().first;
    expect(profiles, hasLength(1));
    final profile = profiles.first;
    expect(profile.secretReference, isNotNull);
    final stored = await credentialStore.readSecret(profile.secretReference!);
    expect(stored, equals('secret-123'));
  });

  test(
    'conserva credencial existente al editar sin nueva contraseña',
    () async {
      await service.save(
        const SaveConnectionProfileInput(
          alias: 'Prod',
          host: 'prod.example.com',
          port: 22,
          username: 'admin',
          authenticationKind: AuthenticationKind.password,
          identityId: null,
          initialPath: '/srv',
          rememberPassword: true,
          password: 'secret-1',
        ),
      );
      final created = (await repository.watchProfiles().first).single;

      await service.save(
        SaveConnectionProfileInput(
          id: created.id,
          alias: 'Producción',
          host: created.host,
          port: created.port,
          username: created.username,
          authenticationKind: AuthenticationKind.password,
          identityId: null,
          initialPath: created.initialPath,
          rememberPassword: true,
          password: '',
        ),
      );

      final updated = await repository.getById(created.id);
      expect(updated, isNotNull);
      expect(updated!.secretReference, equals(created.secretReference));
      final stored = await credentialStore.readSecret(updated.secretReference!);
      expect(stored, equals('secret-1'));
    },
  );

  test(
    'programa limpieza de secreto al retirar autenticación por contraseña',
    () async {
      await database
          .into(database.identities)
          .insert(
            IdentitiesCompanion.insert(
              id: 'id-1',
              label: 'Main key',
              algorithm: 'ssh-ed25519',
              publicKey: 'ssh-ed25519 AAAA',
              fingerprint: 'SHA256:abc',
              createdAt: 1,
            ),
          );

      await service.save(
        const SaveConnectionProfileInput(
          alias: 'Prod',
          host: 'prod.example.com',
          port: 22,
          username: 'admin',
          authenticationKind: AuthenticationKind.password,
          identityId: null,
          initialPath: '/srv',
          rememberPassword: true,
          password: 'secret-1',
        ),
      );
      final created = (await repository.watchProfiles().first).single;
      final previousRef = created.secretReference!;

      await service.save(
        SaveConnectionProfileInput(
          id: created.id,
          alias: created.alias,
          host: created.host,
          port: created.port,
          username: created.username,
          authenticationKind: AuthenticationKind.key,
          identityId: 'id-1',
          initialPath: created.initialPath,
          rememberPassword: false,
          password: null,
        ),
      );

      final pending = await database.select(database.secretCleanup).get();
      expect(pending.map((item) => item.secretRef), contains(previousRef));
    },
  );
}
