import '../entities/session_prompts.dart';
import '../entities/ssh_session.dart';
import '../services/ssh_connection_factory.dart';

typedef PasswordPrompt = Future<String?> Function();
typedef KeyPassphrasePrompt = Future<String?> Function();
typedef HostVerificationPromptHandler = Future<HostVerificationAction> Function(
  HostVerificationPrompt prompt,
);
typedef KeyboardInteractivePromptHandler = Future<List<String>?> Function(
  KeyboardInteractivePrompt prompt,
);

class ConnectSessionInput {
  const ConnectSessionInput({
    required this.profileId,
    this.passwordPrompt,
    this.keyPassphrasePrompt,
    this.hostVerificationPrompt,
    this.keyboardInteractivePrompt,
    this.connectionTimeout = const Duration(seconds: 10),
    this.handshakeTimeout = const Duration(seconds: 10),
    this.authenticationTimeout = const Duration(seconds: 20),
  });

  final String profileId;
  final PasswordPrompt? passwordPrompt;
  final KeyPassphrasePrompt? keyPassphrasePrompt;
  final HostVerificationPromptHandler? hostVerificationPrompt;
  final KeyboardInteractivePromptHandler? keyboardInteractivePrompt;
  final Duration connectionTimeout;
  final Duration handshakeTimeout;
  final Duration authenticationTimeout;
}

abstract interface class SshSessionManager {
  Stream<List<SshSession>> watchSessions();

  Future<SshSession> connect(ConnectSessionInput input);

  Future<SshSession> reconnect({
    required String sessionId,
    PasswordPrompt? passwordPrompt,
    KeyPassphrasePrompt? keyPassphrasePrompt,
    HostVerificationPromptHandler? hostVerificationPrompt,
    KeyboardInteractivePromptHandler? keyboardInteractivePrompt,
  });

  Future<void> disconnect(String sessionId);

  SshSession? getSession(String sessionId);

  Future<T> withSftpClient<T>(
    String sessionId,
    Future<T> Function(SshSftpClient client) action,
  );

  Future<SshShellSession> openShellSession(
    String sessionId, {
    int columns = 120,
    int rows = 40,
  });

  Future<SshPortForward> openLocalPortForward({
    required String sessionId,
    required String remoteHost,
    required int remotePort,
    required String bindHost,
    required int bindPort,
  });

  Future<SshPortForward> openRemotePortForward({
    required String sessionId,
    required String localHost,
    required int localPort,
    required String bindHost,
    required int bindPort,
  });

  Future<SshPortForward> openDynamicPortForward({
    required String sessionId,
    required String bindHost,
    required int bindPort,
  });

  Future<void> dispose();
}
