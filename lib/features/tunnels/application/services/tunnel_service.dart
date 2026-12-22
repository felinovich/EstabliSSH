import 'dart:async';
import 'dart:io';

import '../../domain/entities/tunnel_capabilities.dart';
import '../../domain/entities/tunnel_configuration.dart';
import '../../domain/entities/tunnel_failure.dart';
import '../../domain/entities/tunnel_session.dart';
import '../../domain/entities/tunnel_state.dart';
import '../../domain/entities/tunnel_type.dart';
import '../../domain/repositories/tunnel_configurations_repository.dart';
import '../../domain/services/tunnel_manager.dart';
import '../../../sessions/domain/entities/ssh_session.dart';
import '../../../sessions/domain/repositories/ssh_session_manager.dart';
import '../../../sessions/domain/services/ssh_connection_factory.dart';

class TunnelService implements TunnelManager {
  TunnelService(this._repository, this._sessionManager) {
    _sessionSubscription = _sessionManager.watchSessions().listen(
      _handleSessionChanges,
    );
  }

  final TunnelConfigurationsRepository _repository;
  final SshSessionManager _sessionManager;

  final _tunnelController = StreamController<List<TunnelSession>>.broadcast();
  final _activeTunnels = <String, _ActiveTunnel>{};
  StreamSubscription<List<SshSession>>? _sessionSubscription;

  @override
  Stream<List<TunnelConfiguration>> watchConfigurations() {
    return _repository.watchAll();
  }

  @override
  Stream<List<TunnelSession>> watchTunnelSessions() {
    _emit();
    return _tunnelController.stream;
  }

  @override
  TunnelCapabilities capabilities() {
    return const TunnelCapabilities(
      supportsLocal: true,
      supportsRemote: true,
      supportsDynamic: true,
      supportsJumpHost: false,
    );
  }

  @override
  Future<TunnelConfiguration> saveConfiguration(
    TunnelConfiguration input,
  ) async {
    _validateConfiguration(input);
    final normalized = input.copyWith(
      name: input.name.trim(),
      listenAddress: input.listenAddress.trim(),
      destinationAddress: input.destinationAddress?.trim(),
      updatedAt: DateTime.now().toUtc(),
      clearError: true,
    );
    await _repository.save(normalized);
    return normalized;
  }

  @override
  Future<void> deleteConfiguration(String configurationId) async {
    await stopTunnel(configurationId);
    await _repository.deleteById(configurationId);
  }

  @override
  Future<TunnelSession> startTunnel({
    required String configurationId,
    required String sessionId,
  }) async {
    final configuration = await _repository.getById(configurationId);
    if (configuration == null) {
      throw const TunnelFailure(
        code: 'configuration_not_found',
        message: 'La configuración del túnel no existe.',
      );
    }

    _validateConfiguration(configuration);
    final activeSession = _sessionManager.getSession(sessionId);
    if (activeSession == null ||
        activeSession.state != SshSessionState.connected) {
      throw const TunnelFailure(
        code: 'session_not_connected',
        message: 'La sesión SSH seleccionada no está conectada.',
      );
    }
    if (activeSession.profileId != configuration.profileId) {
      throw const TunnelFailure(
        code: 'profile_mismatch',
        message: 'La sesión seleccionada no corresponde al perfil de la configuración.',
      );
    }

    if (_activeTunnels.containsKey(configuration.id)) {
      throw const TunnelFailure(
        code: 'already_active',
        message: 'Este túnel ya está activo.',
      );
    }

    _ensureNotDuplicated(configuration);
    await _ensureLocalPortAvailability(configuration);

    final starting = TunnelSession(
      configuration: configuration,
      sessionId: sessionId,
      state: TunnelState.starting,
      effectiveListenAddress: configuration.listenAddress,
      effectiveListenPort: configuration.listenPort,
      updatedAt: DateTime.now().toUtc(),
    );
    _activeTunnels[configuration.id] = _ActiveTunnel(
      session: starting,
      forward: null,
    );
    _emit();

    try {
      final forward = await _openForward(
        configuration: configuration,
        sessionId: sessionId,
      );
      final active = starting.copyWith(
        state: TunnelState.active,
        effectiveListenAddress: forward.host,
        effectiveListenPort: forward.port,
        startedAt: DateTime.now().toUtc(),
        updatedAt: DateTime.now().toUtc(),
        clearError: true,
      );
      _activeTunnels[configuration.id] = _ActiveTunnel(
        session: active,
        forward: forward,
      );
      _emit();
      unawaited(_watchForwardCompletion(configuration.id, forward));
      await _repository.save(configuration.copyWith(clearError: true));
      return active;
    } catch (error) {
      _activeTunnels.remove(configuration.id);
      const message = 'start_failed';
      await _repository.save(
        configuration.copyWith(
          updatedAt: DateTime.now().toUtc(),
          lastError: message,
        ),
      );
      _emit();
      throw TunnelFailure(code: 'start_failed', message: message);
    }
  }

  @override
  Future<void> stopTunnel(String configurationId) async {
    final active = _activeTunnels[configurationId];
    if (active == null) {
      return;
    }
    final stopping = active.session.copyWith(
      state: TunnelState.stopping,
      updatedAt: DateTime.now().toUtc(),
    );
    _activeTunnels[configurationId] = _ActiveTunnel(
      session: stopping,
      forward: active.forward,
    );
    _emit();

    try {
      await active.forward?.close();
      await active.forward?.done.timeout(
        const Duration(seconds: 2),
        onTimeout: () {},
      );
      _activeTunnels.remove(configurationId);
      _emit();
    } catch (error) {
      final failed = stopping.copyWith(
        state: TunnelState.failed,
        lastError: 'stop_failed',
        updatedAt: DateTime.now().toUtc(),
      );
      _activeTunnels[configurationId] = _ActiveTunnel(
        session: failed,
        forward: null,
      );
      _emit();
    }
  }

  @override
  Future<void> stopTunnelsForSession(String sessionId) async {
    final ids = _activeTunnels.values
        .where((item) => item.session.sessionId == sessionId)
        .map((item) => item.session.configuration.id)
        .toList(growable: false);
    for (final id in ids) {
      await stopTunnel(id);
    }
  }

  @override
  TunnelSession? getTunnelSession(String configurationId) {
    return _activeTunnels[configurationId]?.session;
  }

  Future<SshPortForward> _openForward({
    required TunnelConfiguration configuration,
    required String sessionId,
  }) {
    switch (configuration.type) {
      case TunnelType.local:
        return _sessionManager.openLocalPortForward(
          sessionId: sessionId,
          remoteHost: configuration.destinationAddress!,
          remotePort: configuration.destinationPort!,
          bindHost: configuration.listenAddress,
          bindPort: configuration.listenPort,
        );
      case TunnelType.remote:
        return _sessionManager.openRemotePortForward(
          sessionId: sessionId,
          localHost: configuration.destinationAddress!,
          localPort: configuration.destinationPort!,
          bindHost: configuration.listenAddress,
          bindPort: configuration.listenPort,
        );
      case TunnelType.dynamic:
        return _sessionManager.openDynamicPortForward(
          sessionId: sessionId,
          bindHost: configuration.listenAddress,
          bindPort: configuration.listenPort,
        );
    }
  }

  Future<void> _watchForwardCompletion(
    String configurationId,
    SshPortForward forward,
  ) async {
    try {
      await forward.done;
    } catch (_) {
      // The active state is updated by callers on explicit stop.
    }
    final active = _activeTunnels[configurationId];
    if (active == null) return;
    if (active.session.state == TunnelState.stopping) return;
    final interrupted = active.session.copyWith(
      state: TunnelState.interrupted,
      lastError: 'connection_closed',
      updatedAt: DateTime.now().toUtc(),
    );
    _activeTunnels[configurationId] = _ActiveTunnel(
      session: interrupted,
      forward: null,
    );
    _emit();
  }

  void _handleSessionChanges(List<SshSession> sessions) {
    final byId = <String, SshSession>{
      for (final item in sessions) item.id: item,
    };
    final disconnected = _activeTunnels.values
        .where((active) {
          final session = byId[active.session.sessionId];
          return session == null || session.state != SshSessionState.connected;
        })
        .map((active) => active.session.configuration.id)
        .toList(growable: false);

    for (final configurationId in disconnected) {
      final active = _activeTunnels[configurationId];
      if (active == null) continue;
      active.forward?.close();
      final interrupted = active.session.copyWith(
        state: TunnelState.interrupted,
        lastError: 'session_closed',
        updatedAt: DateTime.now().toUtc(),
      );
      _activeTunnels[configurationId] = _ActiveTunnel(
        session: interrupted,
        forward: null,
      );
    }
    _emit();
  }

  void _validateConfiguration(TunnelConfiguration configuration) {
    if (configuration.name.trim().isEmpty) {
      throw const TunnelFailure(
        code: 'invalid_name',
        message: 'El nombre del túnel es obligatorio.',
      );
    }
    if (!_isValidPort(configuration.listenPort)) {
      throw const TunnelFailure(
        code: 'invalid_listen_port',
        message: 'El puerto de escucha debe estar entre 1 y 65535.',
      );
    }
    if (!_isValidAddress(configuration.listenAddress)) {
      throw const TunnelFailure(
        code: 'invalid_listen_address',
        message: 'La dirección de escucha no es válida.',
      );
    }
    final requiresDestination = configuration.type != TunnelType.dynamic;
    if (requiresDestination &&
        (configuration.destinationAddress == null ||
            configuration.destinationAddress!.trim().isEmpty)) {
      throw const TunnelFailure(
        code: 'invalid_destination',
        message: 'Debe indicar el destino del túnel.',
      );
    }
    if (requiresDestination &&
        !_isValidAddress(configuration.destinationAddress!.trim())) {
      throw const TunnelFailure(
        code: 'invalid_destination_address',
        message: 'La dirección de destino no es válida.',
      );
    }
    if (requiresDestination && !_isValidPort(configuration.destinationPort)) {
      throw const TunnelFailure(
        code: 'invalid_destination_port',
        message: 'El puerto de destino debe estar entre 1 y 65535.',
      );
    }
    if (!_isLoopback(configuration.listenAddress) &&
        !configuration.allowExternalExposure) {
      throw const TunnelFailure(
        code: 'external_exposure_not_allowed',
        message: 'La dirección de escucha expone el túnel fuera de loopback y requiere confirmación explícita.',
      );
    }
  }

  void _ensureNotDuplicated(TunnelConfiguration configuration) {
    for (final active in _activeTunnels.values) {
      if (active.session.state != TunnelState.active) continue;
      final existing = active.session.configuration;
      if (existing.type != configuration.type) continue;
      if (active.session.effectiveListenAddress ==
              configuration.listenAddress &&
          active.session.effectiveListenPort == configuration.listenPort) {
        throw const TunnelFailure(
          code: 'duplicated_binding',
          message: 'Ya existe un túnel activo con la misma dirección y puerto.',
        );
      }
    }
  }

  Future<void> _ensureLocalPortAvailability(
    TunnelConfiguration configuration,
  ) async {
    if (configuration.type == TunnelType.remote) {
      return;
    }
    try {
      final socket = await ServerSocket.bind(
        configuration.listenAddress,
        configuration.listenPort,
      );
      await socket.close();
    } on SocketException catch (error) {
      throw TunnelFailure(
        code: 'port_unavailable',
        message:
            'No se puede usar ${configuration.listenAddress}:${configuration.listenPort}: ${error.message}',
      );
    }
  }

  bool _isValidAddress(String? value) {
    if (value == null) return false;
    final text = value.trim();
    if (text.isEmpty) return false;
    if (text == 'localhost') return true;
    if (InternetAddress.tryParse(text) != null) return true;
    final hostRegExp = RegExp(r'^[a-zA-Z0-9.-]+$');
    return hostRegExp.hasMatch(text);
  }

  bool _isValidPort(int? port) => port != null && port >= 1 && port <= 65535;

  bool _isLoopback(String address) {
    final normalized = address.trim().toLowerCase();
    if (normalized == 'localhost') return true;
    final parsed = InternetAddress.tryParse(normalized);
    return parsed?.isLoopback ?? false;
  }

  void _emit() {
    if (_tunnelController.isClosed) return;
    final values =
        _activeTunnels.values
            .map((item) => item.session)
            .toList(growable: false)
          ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    _tunnelController.add(values);
  }

  @override
  Future<void> dispose() async {
    await _sessionSubscription?.cancel();
    final ids = _activeTunnels.keys.toList(growable: false);
    for (final id in ids) {
      await stopTunnel(id);
    }
    await _tunnelController.close();
  }
}

class _ActiveTunnel {
  const _ActiveTunnel({required this.session, required this.forward});

  final TunnelSession session;
  final SshPortForward? forward;
}
