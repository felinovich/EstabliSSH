import 'dart:async';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:establissh/core/database/app_database.dart';
import 'package:establissh/core/security/flutter_secure_credential_store.dart';
import 'package:establissh/features/connections/data/repositories/drift_connection_profiles_repository.dart';
import 'package:establissh/features/connections/domain/entities/connection_profile.dart';
import 'package:establissh/features/known_hosts/application/services/known_hosts_service.dart';
import 'package:establissh/features/known_hosts/data/repositories/drift_known_hosts_repository.dart';
import 'package:establissh/features/known_hosts/domain/entities/known_host_entry.dart';
import 'package:establissh/features/sessions/data/adapters/dart_ssh_session_manager.dart';
import 'package:establissh/features/sessions/domain/entities/session_prompts.dart';
import 'package:establissh/features/sessions/domain/entities/ssh_session.dart';
import 'package:establissh/features/sessions/domain/repositories/ssh_session_manager.dart';
import 'package:establissh/features/sessions/domain/services/ssh_connection_factory.dart';
import 'package:establissh/features/ssh_keys/data/repositories/drift_ssh_identity_repository.dart';
import 'package:establissh/features/ssh_keys/domain/entities/ssh_identity.dart';

void main() {
  late AppDatabase database;
  late DriftConnectionProfilesRepository profilesRepository;
  late DriftSshIdentityRepository identitiesRepository;
  late DriftKnownHostsRepository knownHostsRepository;
  late KnownHostsService knownHostsService;
  late InMemoryCredentialStore credentialStore;
  late _FakeConnectionFactory connectionFactory;
  late DartSshSessionManager manager;
  late StreamSubscription<List<SshSession>> subscription;
  var latestSessions = const <SshSession>[];

  setUp(() async {
    database = AppDatabase(executor: NativeDatabase.memory());
    profilesRepository = DriftConnectionProfilesRepository(database);
    identitiesRepository = DriftSshIdentityRepository(database);
    knownHostsRepository = DriftKnownHostsRepository(database);
    knownHostsService = KnownHostsService(knownHostsRepository);
    credentialStore = InMemoryCredentialStore();
    connectionFactory = _FakeConnectionFactory();
    manager = DartSshSessionManager(
      profilesRepository,
      identitiesRepository,
      knownHostsRepository,
      knownHostsService,
      credentialStore,
      connectionFactory,
    );
    subscription = manager.watchSessions().listen((items) {
      latestSessions = items;
    });
  });

  tearDown(() async {
    await subscription.cancel();
    await manager.dispose();
    await database.close();
  });

  test(
    'conecta sesión por contraseña con servidor desconocido aprobado',
    () async {
      await credentialStore.writeSecret(
        reference: 'pass-ref',
        secretValue: 'pw',
      );
      await profilesRepository.save(
        ConnectionProfile(
          id: 'profile-1',
          alias: 'Servidor principal',
          host: 'server.local',
          port: 22,
          username: 'admin',
          authenticationKind: AuthenticationKind.password,
          secretReference: 'pass-ref',
          updatedAt: DateTime.now().toUtc(),
        ),
      );

      final session = await manager.connect(
        ConnectSessionInput(
          profileId: 'profile-1',
          hostVerificationPrompt: (_) async => HostVerificationAction.trust,
        ),
      );

      expect(session.profileId, 'profile-1');
      expect(session.hostFingerprint, _FakeConnectionFactory.hostFingerprint);
      await _waitForState(
        latest: () => latestSessions,
        expected: SshSessionState.connected,
      );
      expect(connectionFactory.lastPassword, equals('pw'));

      final trustDecision = await knownHostsRepository.evaluate(
        host: 'server.local',
        port: 22,
        algorithm: _FakeConnectionFactory.hostAlgorithm,
        publicKey: _FakeConnectionFactory.hostFingerprint,
        fingerprint: _FakeConnectionFactory.hostFingerprint,
      );
      expect(trustDecision.result, HostVerificationResult.trusted);
    },
  );

  test('bloquea conexión cuando se rechaza servidor desconocido', () async {
    await credentialStore.writeSecret(reference: 'pass-ref', secretValue: 'pw');
    await profilesRepository.save(
      ConnectionProfile(
        id: 'profile-1',
        alias: 'Servidor principal',
        host: 'server.local',
        port: 22,
        username: 'admin',
        authenticationKind: AuthenticationKind.password,
        secretReference: 'pass-ref',
        updatedAt: DateTime.now().toUtc(),
      ),
    );

    await expectLater(
      () => manager.connect(
        ConnectSessionInput(
          profileId: 'profile-1',
          hostVerificationPrompt: (_) async => HostVerificationAction.reject,
        ),
      ),
      throwsA(isA<Exception>()),
    );

    await _waitForState(
      latest: () => latestSessions,
      expected: SshSessionState.error,
    );
  });

  test('requiere reimportar identidad en formato secreto heredado', () async {
    await identitiesRepository.save(
      SshIdentity(
        id: 'identity-1',
        label: 'legacy',
        algorithm: 'ssh-ed25519',
        publicKey: 'ssh-ed25519 AAAA',
        fingerprint: 'SHA256:test',
        secretReference: 'legacy-ref',
        createdAt: DateTime.now().toUtc(),
      ),
    );
    await credentialStore.writeSecret(
      reference: 'legacy-ref',
      secretValue: 'solo-passphrase-heredada',
    );
    await profilesRepository.save(
      ConnectionProfile(
        id: 'profile-1',
        alias: 'Servidor principal',
        host: 'server.local',
        port: 22,
        username: 'admin',
        authenticationKind: AuthenticationKind.key,
        identityId: 'identity-1',
        updatedAt: DateTime.now().toUtc(),
      ),
    );

    await expectLater(
      () => manager.connect(const ConnectSessionInput(profileId: 'profile-1')),
      throwsA(
        predicate(
          (error) =>
              error is SshSessionException &&
              error.message == 'legacy_identity',
        ),
      ),
    );
  });

  test('desconecta sesión conectada', () async {
    await credentialStore.writeSecret(reference: 'pass-ref', secretValue: 'pw');
    await profilesRepository.save(
      ConnectionProfile(
        id: 'profile-1',
        alias: 'Servidor principal',
        host: 'server.local',
        port: 22,
        username: 'admin',
        authenticationKind: AuthenticationKind.password,
        secretReference: 'pass-ref',
        updatedAt: DateTime.now().toUtc(),
      ),
    );
    final session = await manager.connect(
      ConnectSessionInput(
        profileId: 'profile-1',
        hostVerificationPrompt: (_) async => HostVerificationAction.trust,
      ),
    );

    await manager.disconnect(session.id);
    await _waitForState(
      latest: () => latestSessions,
      expected: SshSessionState.disconnected,
    );
  });
}

Future<void> _waitForState({
  required List<SshSession> Function() latest,
  required SshSessionState expected,
  Duration timeout = const Duration(seconds: 2),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    final items = latest();
    if (items.isNotEmpty && items.first.state == expected) {
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  final items = latest();
  fail(
    'No se alcanzó el estado esperado $expected. Último estado: '
    '${items.isEmpty ? 'sin sesiones' : items.first.state}.',
  );
}

class _FakeConnectionFactory implements SshConnectionFactory {
  static const hostAlgorithm = 'ssh-ed25519';
  static const hostFingerprint = 'SHA256:test-fingerprint';
  final _connection = _FakeConnection();
  String? lastPassword;

  @override
  Future<SshConnection> open(SshConnectionRequest request) async {
    final isTrusted = await request.verifyHostKey(
      algorithm: hostAlgorithm,
      fingerprint: hostFingerprint,
    );
    if (!isTrusted) {
      throw Exception('Host verification rejected');
    }

    if (request.passwordRequest != null) {
      lastPassword = await request.passwordRequest!.call();
    }
    return _connection;
  }
}

class _FakeConnection implements SshConnection {
  _FakeConnection() {
    _authenticated.complete();
  }

  final Completer<void> _authenticated = Completer<void>();
  final Completer<void> _done = Completer<void>();
  bool _isClosed = false;

  @override
  Future<void> get authenticated => _authenticated.future;

  @override
  Future<void> get done => _done.future;

  @override
  bool get isClosed => _isClosed;

  @override
  Future<SshSftpClient> openSftpClient() async => _FakeSftpClient();

  @override
  Future<SshShellSession> openShell({int columns = 120, int rows = 40}) async {
    return _FakeShellSession();
  }

  @override
  Future<SshPortForward> forwardDynamic({
    required String bindHost,
    required int bindPort,
  }) async => _FakePortForward(host: bindHost, port: bindPort);

  @override
  Future<SshPortForward> forwardLocalPort({
    required String remoteHost,
    required int remotePort,
    required String bindHost,
    required int bindPort,
  }) async => _FakePortForward(host: bindHost, port: bindPort);

  @override
  Future<SshPortForward> forwardRemotePort({
    required String localHost,
    required int localPort,
    required String bindHost,
    required int bindPort,
  }) async => _FakePortForward(host: bindHost, port: bindPort);

  @override
  void close() {
    _isClosed = true;
    if (!_done.isCompleted) {
      _done.complete();
    }
  }
}

class _FakePortForward implements SshPortForward {
  _FakePortForward({required this.host, required this.port});

  @override
  final String host;

  @override
  final int port;

  final Completer<void> _done = Completer<void>();
  bool _isClosed = false;

  @override
  Future<void> close() async {
    _isClosed = true;
    if (!_done.isCompleted) {
      _done.complete();
    }
  }

  @override
  Future<void> get done => _done.future;

  @override
  bool get isClosed => _isClosed;
}

class _FakeSftpClient implements SshSftpClient {
  @override
  Future<String> absolute(String path) async => path;

  @override
  Future<void> close() async {}

  @override
  Future<void> createDirectory(String path) async {}

  @override
  Future<void> createLink({
    required String linkPath,
    required String targetPath,
  }) async {}

  @override
  Future<List<SshSftpName>> listDirectory(String path) async => const [];

  @override
  Future<String> readLink(String path) async => '';

  @override
  Future<void> removeDirectory(String path) async {}

  @override
  Future<void> removeFile(String path) async {}

  @override
  Future<void> rename(String oldPath, String newPath) async {}

  @override
  Future<void> setPermissions(String path, int mode) async {}

  @override
  Future<Uint8List> readFileBytes(String path) async => Uint8List(0);

  @override
  Stream<Uint8List> readFileStream(
    String path, {
    int? length,
    int offset = 0,
  }) => const Stream<Uint8List>.empty();

  @override
  Future<void> writeFileBytes(
    String path,
    Uint8List bytes, {
    bool truncate = true,
    bool exclusive = false,
  }) async {}

  @override
  Future<void> writeFileStream(
    String path,
    Stream<Uint8List> chunks, {
    bool truncate = true,
    bool exclusive = false,
  }) async {}

  @override
  Future<SshSftpAttributes> stat(String path, {bool followLink = true}) async {
    return const SshSftpAttributes(
      type: SshSftpEntryType.other,
      size: null,
      modifyTime: null,
      permissions: null,
    );
  }
}

class _FakeShellSession implements SshShellSession {
  @override
  void close() {}

  @override
  Future<void> get done async {}

  @override
  StreamSink<Uint8List> get stdin => StreamController<Uint8List>().sink;

  @override
  Stream<Uint8List> get stderr => const Stream.empty();

  @override
  Stream<Uint8List> get stdout => const Stream.empty();

  @override
  void resize({required int columns, required int rows}) {}
}
