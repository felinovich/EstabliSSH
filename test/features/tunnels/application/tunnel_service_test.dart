import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:establissh/features/sessions/domain/entities/ssh_session.dart';
import 'package:establissh/features/sessions/domain/repositories/ssh_session_manager.dart';
import 'package:establissh/features/sessions/domain/services/ssh_connection_factory.dart';
import 'package:establissh/features/tunnels/application/services/tunnel_service.dart';
import 'package:establissh/features/tunnels/domain/entities/tunnel_configuration.dart';
import 'package:establissh/features/tunnels/domain/entities/tunnel_failure.dart';
import 'package:establissh/features/tunnels/domain/entities/tunnel_state.dart';
import 'package:establissh/features/tunnels/domain/entities/tunnel_type.dart';
import 'package:establissh/features/tunnels/domain/repositories/tunnel_configurations_repository.dart';

void main() {
  test('inicia túnel local y lo detiene sin cerrar la sesión SSH', () async {
    final repository = _InMemoryTunnelRepository();
    final sessions = _FakeSessionManager();
    final service = TunnelService(repository, sessions);

    final config = TunnelConfiguration(
      id: 'tunnel-1',
      name: 'Local test',
      profileId: 'profile-1',
      type: TunnelType.local,
      listenAddress: '127.0.0.1',
      listenPort: 19080,
      destinationAddress: '127.0.0.1',
      destinationPort: 8080,
      allowExternalExposure: false,
      createdAt: DateTime.now().toUtc(),
      updatedAt: DateTime.now().toUtc(),
    );
    await repository.save(config);

    final started = await service.startTunnel(
      configurationId: config.id,
      sessionId: 'session-1',
    );
    expect(started.state, TunnelState.active);
    expect(service.getTunnelSession(config.id)?.state, TunnelState.active);

    await service.stopTunnel(config.id);
    expect(service.getTunnelSession(config.id), isNull);
    expect(sessions.disconnectCalls, 0);

    await service.dispose();
  });

  test('bloquea exposición externa sin consentimiento explícito', () async {
    final repository = _InMemoryTunnelRepository();
    final sessions = _FakeSessionManager();
    final service = TunnelService(repository, sessions);
    final config = TunnelConfiguration(
      id: 'tunnel-2',
      name: 'External',
      profileId: 'profile-1',
      type: TunnelType.local,
      listenAddress: '0.0.0.0',
      listenPort: 19081,
      destinationAddress: '127.0.0.1',
      destinationPort: 8081,
      allowExternalExposure: false,
      createdAt: DateTime.now().toUtc(),
      updatedAt: DateTime.now().toUtc(),
    );
    await repository.save(config);

    expect(
      () => service.startTunnel(
        configurationId: config.id,
        sessionId: 'session-1',
      ),
      throwsA(
        isA<TunnelFailure>().having(
          (item) => item.code,
          'code',
          'external_exposure_not_allowed',
        ),
      ),
    );

    await service.dispose();
  });
}

class _InMemoryTunnelRepository implements TunnelConfigurationsRepository {
  final _items = <String, TunnelConfiguration>{};
  final _controller = StreamController<List<TunnelConfiguration>>.broadcast();

  @override
  Future<void> deleteById(String id) async {
    _items.remove(id);
    _emit();
  }

  @override
  Future<TunnelConfiguration?> getById(String id) async => _items[id];

  @override
  Future<void> save(TunnelConfiguration configuration) async {
    _items[configuration.id] = configuration;
    _emit();
  }

  @override
  Stream<List<TunnelConfiguration>> watchAll() {
    _emit();
    return _controller.stream;
  }

  void _emit() {
    final values = _items.values.toList(growable: false)
      ..sort((a, b) => a.name.compareTo(b.name));
    _controller.add(values);
  }
}

class _FakeSessionManager implements SshSessionManager {
  final _sessionsController = StreamController<List<SshSession>>.broadcast();
  int disconnectCalls = 0;
  final SshSession _connectedSession = SshSession(
    id: 'session-1',
    profileId: 'profile-1',
    profileAlias: 'Profile 1',
    host: 'server.local',
    port: 22,
    username: 'admin',
    state: SshSessionState.connected,
    createdAt: DateTime.now().toUtc(),
    updatedAt: DateTime.now().toUtc(),
  );

  @override
  Future<SshSession> connect(ConnectSessionInput input) {
    throw UnimplementedError();
  }

  @override
  Future<void> disconnect(String sessionId) async {
    disconnectCalls++;
  }

  @override
  Future<void> dispose() async {}

  @override
  SshSession? getSession(String sessionId) =>
      sessionId == _connectedSession.id ? _connectedSession : null;

  @override
  Future<SshPortForward> openDynamicPortForward({
    required String sessionId,
    required String bindHost,
    required int bindPort,
  }) async => _FakeForward(bindHost, bindPort);

  @override
  Future<SshPortForward> openLocalPortForward({
    required String sessionId,
    required String remoteHost,
    required int remotePort,
    required String bindHost,
    required int bindPort,
  }) async => _FakeForward(bindHost, bindPort);

  @override
  Future<SshPortForward> openRemotePortForward({
    required String sessionId,
    required String localHost,
    required int localPort,
    required String bindHost,
    required int bindPort,
  }) async => _FakeForward(bindHost, bindPort);

  @override
  Future<SshSession> reconnect({
    required String sessionId,
    PasswordPrompt? passwordPrompt,
    KeyPassphrasePrompt? keyPassphrasePrompt,
    HostVerificationPromptHandler? hostVerificationPrompt,
    KeyboardInteractivePromptHandler? keyboardInteractivePrompt,
  }) {
    throw UnimplementedError();
  }

  @override
  Stream<List<SshSession>> watchSessions() {
    _sessionsController.add([_connectedSession]);
    return _sessionsController.stream;
  }

  @override
  Future<T> withSftpClient<T>(
    String sessionId,
    Future<T> Function(SshSftpClient client) action,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<SshShellSession> openShellSession(
    String sessionId, {
    int columns = 120,
    int rows = 40,
  }) {
    throw UnimplementedError();
  }
}

class _FakeForward implements SshPortForward {
  _FakeForward(this.host, this.port);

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
