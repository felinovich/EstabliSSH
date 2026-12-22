import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:establissh/core/database/app_database.dart';
import 'package:establissh/core/filesystem/file_list_options.dart';
import 'package:establissh/core/security/flutter_secure_credential_store.dart';
import 'package:establissh/features/connections/data/repositories/drift_connection_profiles_repository.dart';
import 'package:establissh/features/connections/domain/entities/connection_profile.dart';
import 'package:establissh/features/known_hosts/application/services/known_hosts_service.dart';
import 'package:establissh/features/known_hosts/data/repositories/drift_known_hosts_repository.dart';
import 'package:establissh/features/remote_files/data/adapters/sftp_remote_file_system.dart';
import 'package:establissh/features/sessions/data/adapters/dart_ssh_connection_factory.dart';
import 'package:establissh/features/sessions/data/adapters/dart_ssh_session_manager.dart';

import 'isolated_host.dart';

import 'package:establissh/features/sessions/domain/repositories/ssh_session_manager.dart';
import 'package:establissh/features/ssh_keys/data/repositories/drift_ssh_identity_repository.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final host = readSshEnv('HOST');
  final user = readSshEnv('USER');
  final password = readSshEnv('PASSWORD');
  final remoteDir = readSshEnv('REMOTE_DIR').isEmpty
      ? '.'
      : readSshEnv('REMOTE_DIR');

  final shouldSkip =
      !isolatedHostReady || host.isEmpty || user.isEmpty || password.isEmpty;

  testWidgets('lista directorio remoto y crea/borra carpeta por SFTP', (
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
    final remoteFs = SftpRemoteFileSystem(manager);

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

    final initial = await remoteFs.resolveInitialDirectory(
      sessionId: session.id,
      preferredPath: remoteDir,
    );
    final listing = await remoteFs.listDirectory(
      sessionId: session.id,
      path: initial,
      options: const FileListOptions(showHidden: true),
    );
    expect(listing.path, isNotEmpty);

    final testDirName = 'establissh-stage4-itest';
    await remoteFs.createDirectory(
      sessionId: session.id,
      parentPath: initial,
      name: testDirName,
    );

    final created = await remoteFs.stat(
      sessionId: session.id,
      path: '$initial/$testDirName',
      followLink: false,
    );
    expect(created.isDirectory, isTrue);

    await remoteFs.delete(
      sessionId: session.id,
      path: '$initial/$testDirName',
      type: created.type,
    );
  }, skip: shouldSkip);
}
