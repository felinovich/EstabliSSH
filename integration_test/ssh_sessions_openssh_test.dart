import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:establissh/core/database/app_database.dart';
import 'package:establissh/core/security/flutter_secure_credential_store.dart';
import 'package:establissh/features/connections/data/repositories/drift_connection_profiles_repository.dart';
import 'package:establissh/features/connections/domain/entities/connection_profile.dart';
import 'package:establissh/features/known_hosts/application/services/known_hosts_service.dart';
import 'package:establissh/features/known_hosts/data/repositories/drift_known_hosts_repository.dart';
import 'package:establissh/features/sessions/data/adapters/dart_ssh_connection_factory.dart';
import 'package:establissh/features/sessions/data/adapters/dart_ssh_session_manager.dart';

import 'isolated_host.dart';

import 'package:establissh/features/sessions/domain/entities/ssh_session.dart';
import 'package:establissh/features/sessions/domain/repositories/ssh_session_manager.dart';
import 'package:establissh/features/ssh_keys/data/repositories/drift_ssh_identity_repository.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final host = readSshEnv('HOST');
  final user = readSshEnv('USER');
  final password = readSshEnv('PASSWORD');

  final shouldSkip =
      !isolatedHostReady || host.isEmpty || user.isEmpty || password.isEmpty;

  testWidgets('establece y cierra una sesión SSH real contra OpenSSH', (
    tester,
  ) async {
    final database = AppDatabase(executor: NativeDatabase.memory());
    final profilesRepository = DriftConnectionProfilesRepository(database);
    final identitiesRepository = DriftSshIdentityRepository(database);
    final knownHostsRepository = DriftKnownHostsRepository(database);
    final knownHostsService = KnownHostsService(knownHostsRepository);
    final credentialStore = InMemoryCredentialStore();
    final manager = DartSshSessionManager(
      profilesRepository,
      identitiesRepository,
      knownHostsRepository,
      knownHostsService,
      credentialStore,
      const DartSshConnectionFactory(),
    );
    addTearDown(() async {
      await manager.dispose();
      await database.close();
    });

    await credentialStore.writeSecret(
      reference: 'integration-password-ref',
      secretValue: password,
    );
    await profilesRepository.save(
      ConnectionProfile(
        id: 'integration-profile',
        alias: 'OpenSSH',
        host: host,
        port: testPort,
        username: user,
        authenticationKind: AuthenticationKind.password,
        secretReference: 'integration-password-ref',
        updatedAt: DateTime.now().toUtc(),
      ),
    );

    final session = await manager.connect(
      ConnectSessionInput(
        profileId: 'integration-profile',
        hostVerificationPrompt: verifyTestHost,
      ),
    );

    expect(session.state, SshSessionState.connected);

    await manager.disconnect(session.id);
    expect(manager.getSession(session.id)?.state, SshSessionState.disconnected);
  }, skip: shouldSkip);
}
