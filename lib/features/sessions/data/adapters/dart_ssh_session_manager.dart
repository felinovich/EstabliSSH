import 'dart:async';

import 'package:dartssh2/dartssh2.dart'
    show SSHAuthError, SftpStatusError, SftpStatusCode;

import '../../../../core/errors/app_error.dart';

import '../../../../core/security/credential_store.dart';
import '../../../../core/utils/opaque_id.dart';
import '../../../connections/domain/entities/connection_profile.dart';
import '../../../connections/domain/repositories/connection_profiles_repository.dart';
import '../../../known_hosts/application/services/known_hosts_service.dart';
import '../../../known_hosts/domain/entities/known_host_entry.dart';
import '../../../known_hosts/domain/repositories/known_hosts_repository.dart';
import '../../../ssh_keys/application/services/ssh_identity_secret_codec.dart';
import '../../../ssh_keys/domain/repositories/ssh_identity_repository.dart';
import '../../domain/entities/session_prompts.dart';
import '../../domain/entities/ssh_session.dart';
import '../../domain/repositories/ssh_session_manager.dart';
import '../../domain/services/ssh_connection_factory.dart';

class SshSessionException implements Exception {
  const SshSessionException(this.message);

  final String message;

  @override
  String toString() => message;
}

class DartSshSessionManager implements SshSessionManager {
  DartSshSessionManager(
    this._profilesRepository,
    this._identitiesRepository,
    this._knownHostsRepository,
    this._knownHostsService,
    this._credentialStore,
    this._connectionFactory, {
    SshIdentitySecretCodec? identitySecretCodec,
  }) : _identitySecretCodec =
           identitySecretCodec ?? const SshIdentitySecretCodec();

  final ConnectionProfilesRepository _profilesRepository;
  final SshIdentityRepository _identitiesRepository;
  final KnownHostsRepository _knownHostsRepository;
  final KnownHostsService _knownHostsService;
  final CredentialStore _credentialStore;
  final SshConnectionFactory _connectionFactory;
  final SshIdentitySecretCodec _identitySecretCodec;

  final _sessions = <String, SshSession>{};
  final _connections = <String, SshConnection>{};
  final _controller = StreamController<List<SshSession>>.broadcast();
  bool _isDisposed = false;

  @override
  Stream<List<SshSession>> watchSessions() {
    _emit();
    return _controller.stream;
  }

  @override
  Future<SshSession> connect(ConnectSessionInput input) async {
    return _openSession(input: input, sessionId: newOpaqueId('session'));
  }

  @override
  Future<SshSession> reconnect({
    required String sessionId,
    PasswordPrompt? passwordPrompt,
    KeyPassphrasePrompt? keyPassphrasePrompt,
    HostVerificationPromptHandler? hostVerificationPrompt,
    KeyboardInteractivePromptHandler? keyboardInteractivePrompt,
  }) async {
    final existing = _sessions[sessionId];
    if (existing == null) {
      throw const SshSessionException('session_missing');
    }
    return _openSession(
      sessionId: sessionId,
      input: ConnectSessionInput(
        profileId: existing.profileId,
        passwordPrompt: passwordPrompt,
        keyPassphrasePrompt: keyPassphrasePrompt,
        hostVerificationPrompt: hostVerificationPrompt,
        keyboardInteractivePrompt: keyboardInteractivePrompt,
      ),
      isReconnect: true,
    );
  }

  @override
  Future<void> disconnect(String sessionId) async {
    final existing = _sessions[sessionId];
    if (existing == null) return;

    final connection = _connections[sessionId];
    if (connection == null) {
      _saveSession(
        existing.copyWith(
          state: SshSessionState.disconnected,
          updatedAt: DateTime.now().toUtc(),
          clearError: true,
        ),
      );
      return;
    }

    _saveSession(
      existing.copyWith(
        state: SshSessionState.closing,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
    connection.close();
    await connection.done.timeout(const Duration(seconds: 3), onTimeout: () {});
    _connections.remove(sessionId);
    final after = _sessions[sessionId];
    if (after != null) {
      _saveSession(
        after.copyWith(
          state: SshSessionState.disconnected,
          updatedAt: DateTime.now().toUtc(),
          clearError: true,
        ),
      );
    }
  }

  @override
  SshSession? getSession(String sessionId) => _sessions[sessionId];

  @override
  Future<T> withSftpClient<T>(
    String sessionId,
    Future<T> Function(SshSftpClient client) action,
  ) async {
    final session = _sessions[sessionId];
    if (session == null) {
      throw const SshSessionException('session_missing');
    }
    if (session.state != SshSessionState.connected) {
      throw const SshSessionException('sftp_disconnected');
    }
    final connection = _connections[sessionId];
    if (connection == null || connection.isClosed) {
      throw const SshSessionException('transport_missing');
    }

    final client = await connection.openSftpClient();
    try {
      return await action(client);
    } on SftpStatusError catch (error) {
      if (error.code == SftpStatusCode.permissionDenied) {
        throw const PermissionDenied();
      }
      rethrow;
    } finally {
      await client.close();
    }
  }

  @override
  Future<SshShellSession> openShellSession(
    String sessionId, {
    int columns = 120,
    int rows = 40,
  }) async {
    final session = _sessions[sessionId];
    if (session == null) {
      throw const SshSessionException('session_missing');
    }
    if (session.state != SshSessionState.connected) {
      throw const SshSessionException('terminal_disconnected');
    }
    final connection = _connections[sessionId];
    if (connection == null || connection.isClosed) {
      throw const SshSessionException('transport_missing');
    }
    return connection.openShell(columns: columns, rows: rows);
  }

  @override
  Future<SshPortForward> openLocalPortForward({
    required String sessionId,
    required String remoteHost,
    required int remotePort,
    required String bindHost,
    required int bindPort,
  }) async {
    final connection = _requireConnectedTransport(
      sessionId: sessionId,
      operation: 'iniciar túnel local',
    );
    return connection.forwardLocalPort(
      remoteHost: remoteHost,
      remotePort: remotePort,
      bindHost: bindHost,
      bindPort: bindPort,
    );
  }

  @override
  Future<SshPortForward> openRemotePortForward({
    required String sessionId,
    required String localHost,
    required int localPort,
    required String bindHost,
    required int bindPort,
  }) async {
    final connection = _requireConnectedTransport(
      sessionId: sessionId,
      operation: 'iniciar túnel remoto',
    );
    return connection.forwardRemotePort(
      localHost: localHost,
      localPort: localPort,
      bindHost: bindHost,
      bindPort: bindPort,
    );
  }

  @override
  Future<SshPortForward> openDynamicPortForward({
    required String sessionId,
    required String bindHost,
    required int bindPort,
  }) async {
    final connection = _requireConnectedTransport(
      sessionId: sessionId,
      operation: 'iniciar túnel dinámico',
    );
    return connection.forwardDynamic(bindHost: bindHost, bindPort: bindPort);
  }

  @override
  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    final entries = _connections.entries.toList(growable: false);
    for (final entry in entries) {
      entry.value.close();
      await entry.value.done.timeout(
        const Duration(seconds: 3),
        onTimeout: () {},
      );
    }
    _connections.clear();
    await _controller.close();
  }

  Future<SshSession> _openSession({
    required ConnectSessionInput input,
    required String sessionId,
    bool isReconnect = false,
  }) async {
    _ensureNotDisposed();
    final now = DateTime.now().toUtc();
    final previous = _sessions[sessionId];

    final profile = await _profilesRepository.getById(input.profileId);
    if (profile == null) {
      throw const SshSessionException('profile_missing');
    }

    final initial = SshSession(
      id: sessionId,
      profileId: profile.id,
      profileAlias: profile.alias,
      host: profile.host,
      port: profile.port,
      username: profile.username,
      state: isReconnect
          ? SshSessionState.reconnecting
          : SshSessionState.connecting,
      createdAt: previous?.createdAt ?? now,
      updatedAt: now,
    );
    _saveSession(initial);

    final authMaterial = await _resolveAuthenticationMaterial(profile, input);
    String? pendingFailure;

    SshConnection? connection;
    try {
      connection = await _connectionFactory.open(
        SshConnectionRequest(
          host: profile.host,
          port: profile.port,
          username: profile.username,
          connectionTimeout: input.connectionTimeout,
          handshakeTimeout: input.handshakeTimeout,
          authenticationTimeout: input.authenticationTimeout,
          verifyHostKey: ({required algorithm, required fingerprint}) async {
            _updateState(
              sessionId,
              SshSessionState.verifyingIdentity,
              clearError: true,
            );
            final decision = await _knownHostsRepository.evaluate(
              host: profile.host,
              port: profile.port,
              algorithm: algorithm,
              publicKey: fingerprint,
              fingerprint: fingerprint,
            );
            switch (decision.result) {
              case HostVerificationResult.trusted:
                return true;
              case HostVerificationResult.revoked:
                pendingFailure = 'host_revoked';
                return false;
              case HostVerificationResult.verificationError:
                pendingFailure = 'host_validation_failed';
                return false;
              case HostVerificationResult.unknown:
                final prompt = input.hostVerificationPrompt;
                if (prompt == null) {
                  pendingFailure = 'unknown_host';
                  return false;
                }
                final action = await prompt(
                  HostVerificationPrompt(
                    host: profile.host,
                    port: profile.port,
                    algorithm: algorithm,
                    fingerprint: fingerprint,
                    reason: HostVerificationReason.unknown,
                  ),
                );
                if (action == HostVerificationAction.trust) {
                  await _knownHostsService.trust(
                    host: profile.host,
                    port: profile.port,
                    algorithm: algorithm,
                    publicKey: fingerprint,
                    fingerprint: fingerprint,
                  );
                  return true;
                }
                pendingFailure = 'host_rejected';
                return false;
              case HostVerificationResult.keyChanged:
                final prompt = input.hostVerificationPrompt;
                if (prompt == null) {
                  pendingFailure = 'host_changed';
                  return false;
                }
                final action = await prompt(
                  HostVerificationPrompt(
                    host: profile.host,
                    port: profile.port,
                    algorithm: algorithm,
                    fingerprint: fingerprint,
                    reason: HostVerificationReason.keyChanged,
                    previousFingerprint:
                        decision.conflictingTrusted?.fingerprint,
                  ),
                );
                if (action == HostVerificationAction.replaceTrust &&
                    decision.conflictingTrusted != null) {
                  await _knownHostsService.replaceTrust(
                    previous: decision.conflictingTrusted!,
                    newAlgorithm: algorithm,
                    newPublicKey: fingerprint,
                    newFingerprint: fingerprint,
                  );
                  return true;
                }
                pendingFailure = 'host_change_rejected';
                return false;
            }
          },
          passwordRequest: authMaterial.passwordRequest,
          keyboardInteractiveRequest:
              authMaterial.keyboardInteractiveRequest == null
              ? null
              : ({required title, required instruction, required prompts}) {
                  final callback = authMaterial.keyboardInteractiveRequest!;
                  return callback(
                    KeyboardInteractivePrompt(
                      title: title,
                      instruction: instruction,
                      prompts: prompts
                          .map(
                            (item) => KeyboardInteractiveQuestion(
                              text: item.text,
                              echo: item.echo,
                            ),
                          )
                          .toList(growable: false),
                    ),
                  );
                },
          privateKeys: authMaterial.privateKeys,
        ),
      );

      _connections[sessionId] = connection;
      _updateState(sessionId, SshSessionState.authenticating, clearError: true);
      await connection.authenticated;
      final connected = _sessions[sessionId];
      if (connected != null) {
        _saveSession(
          connected.copyWith(
            state: SshSessionState.connected,
            updatedAt: DateTime.now().toUtc(),
            clearError: true,
          ),
        );
      }

      unawaited(
        connection.done
            .then((_) {
              _connections.remove(sessionId);
              final current = _sessions[sessionId];
              if (current == null || _isDisposed) return;
              if (current.state == SshSessionState.closing) return;
              _saveSession(
                current.copyWith(
                  state: SshSessionState.disconnected,
                  updatedAt: DateTime.now().toUtc(),
                  clearError: true,
                ),
              );
            })
            .catchError((_) {
              _connections.remove(sessionId);
              final current = _sessions[sessionId];
              if (current == null || _isDisposed) return;
              _saveSession(
                current.copyWith(
                  state: SshSessionState.error,
                  updatedAt: DateTime.now().toUtc(),
                  errorMessage: pendingFailure ?? 'session_failed',
                ),
              );
            }),
      );

      return _sessions[sessionId]!;
    } catch (error) {
      connection?.close();
      _connections.remove(sessionId);
      final failed = _sessions[sessionId];
      if (failed != null) {
        _saveSession(
          failed.copyWith(
            state: SshSessionState.error,
            updatedAt: DateTime.now().toUtc(),
            errorMessage: pendingFailure ?? _mapError(error),
          ),
        );
      }
      rethrow;
    }
  }

  Future<_AuthenticationMaterial> _resolveAuthenticationMaterial(
    ConnectionProfile profile,
    ConnectSessionInput input,
  ) async {
    switch (profile.authenticationKind) {
      case AuthenticationKind.password:
        final stored = await _readStoredPassword(profile.secretReference);
        final password = stored ?? await input.passwordPrompt?.call();
        if (password == null || password.isEmpty) {
          throw const SshSessionException('password_missing');
        }
        return _AuthenticationMaterial(
          passwordRequest: () async => password,
          privateKeys: const [],
          keyboardInteractiveRequest: input.keyboardInteractivePrompt,
        );
      case AuthenticationKind.key:
        final identityId = profile.identityId;
        if (identityId == null || identityId.isEmpty) {
          throw const SshSessionException('identity_missing');
        }
        final identity = await _identitiesRepository.getById(identityId);
        if (identity == null) {
          throw const SshSessionException('identity_not_found');
        }
        final ref = identity.secretReference;
        if (ref == null) {
          throw const SshSessionException('key_unavailable');
        }
        final rawSecret = await _credentialStore.readSecret(ref);
        if (rawSecret == null || rawSecret.isEmpty) {
          throw const SshSessionException('stored_key_missing');
        }
        final decoded = _identitySecretCodec.decode(rawSecret);
        if (decoded.privateKeyPem == null || decoded.privateKeyPem!.isEmpty) {
          if (decoded.isLegacyPassphraseOnly) {
            throw const SshSessionException('legacy_identity');
          }
          throw const SshSessionException('invalid_identity');
        }

        final passphrase =
            decoded.passphrase ?? await input.keyPassphrasePrompt?.call();
        return _AuthenticationMaterial(
          passwordRequest: null,
          keyboardInteractiveRequest: input.keyboardInteractivePrompt,
          privateKeys: [
            SshPrivateKeyCredential(
              privateKeyPem: decoded.privateKeyPem!,
              passphrase: passphrase,
            ),
          ],
        );
      case AuthenticationKind.interactive:
        return _AuthenticationMaterial(
          passwordRequest: null,
          privateKeys: const [],
          keyboardInteractiveRequest: input.keyboardInteractivePrompt,
        );
    }
  }

  Future<String?> _readStoredPassword(String? reference) async {
    if (reference == null || reference.isEmpty) return null;
    return _credentialStore.readSecret(reference);
  }

  void _updateState(
    String sessionId,
    SshSessionState state, {
    String? errorMessage,
    bool clearError = false,
  }) {
    final current = _sessions[sessionId];
    if (current == null) return;
    _saveSession(
      current.copyWith(
        state: state,
        updatedAt: DateTime.now().toUtc(),
        errorMessage: errorMessage,
        clearError: clearError,
      ),
    );
  }

  void _saveSession(SshSession session) {
    _sessions[session.id] = session;
    _emit();
  }

  void _emit() {
    if (_controller.isClosed) return;
    final values = _sessions.values.toList(growable: false)
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    _controller.add(values);
  }

  void _ensureNotDisposed() {
    if (_isDisposed) {
      throw const SshSessionException('manager_disposed');
    }
  }

  String _mapError(Object error) {
    return switch (error) {
      SshSessionException(:final message) => message,
      SSHAuthError() => 'authentication_failed',
      _ => 'connection_failed',
    };
  }

  SshConnection _requireConnectedTransport({
    required String sessionId,
    required String operation,
  }) {
    final session = _sessions[sessionId];
    if (session == null) {
      throw const SshSessionException('session_missing');
    }
    if (session.state != SshSessionState.connected) {
      throw SshSessionException(
        'La sesión debe estar conectada para $operation.',
      );
    }
    final connection = _connections[sessionId];
    if (connection == null || connection.isClosed) {
      throw SshSessionException('transport_missing');
    }
    return connection;
  }
}

class _AuthenticationMaterial {
  const _AuthenticationMaterial({
    required this.passwordRequest,
    required this.keyboardInteractiveRequest,
    required this.privateKeys,
  });

  final PasswordRequestHandler? passwordRequest;
  final KeyboardInteractivePromptHandler? keyboardInteractiveRequest;
  final List<SshPrivateKeyCredential> privateKeys;
}
