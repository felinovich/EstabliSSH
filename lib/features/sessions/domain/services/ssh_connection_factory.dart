import 'dart:async';
import 'dart:typed_data';

typedef VerifyHostKeyHandler = Future<bool> Function({
  required String algorithm,
  required String fingerprint,
});

typedef PasswordRequestHandler = Future<String?> Function();
typedef KeyboardInteractiveRequestHandler = Future<List<String>?> Function({
  required String title,
  required String instruction,
  required List<SshKeyboardQuestion> prompts,
});

class SshKeyboardQuestion {
  const SshKeyboardQuestion({required this.text, required this.echo});

  final String text;
  final bool echo;
}

class SshPrivateKeyCredential {
  const SshPrivateKeyCredential({
    required this.privateKeyPem,
    required this.passphrase,
  });

  final String privateKeyPem;
  final String? passphrase;
}

class SshConnectionRequest {
  const SshConnectionRequest({
    required this.host,
    required this.port,
    required this.username,
    required this.connectionTimeout,
    required this.handshakeTimeout,
    required this.authenticationTimeout,
    required this.verifyHostKey,
    required this.passwordRequest,
    required this.keyboardInteractiveRequest,
    required this.privateKeys,
  });

  final String host;
  final int port;
  final String username;
  final Duration connectionTimeout;
  final Duration handshakeTimeout;
  final Duration authenticationTimeout;
  final VerifyHostKeyHandler verifyHostKey;
  final PasswordRequestHandler? passwordRequest;
  final KeyboardInteractiveRequestHandler? keyboardInteractiveRequest;
  final List<SshPrivateKeyCredential> privateKeys;
}

enum SshSftpEntryType { file, directory, symlink, other }

class SshSftpPermissions {
  const SshSftpPermissions(this.mode);

  final int mode;
}

class SshSftpAttributes {
  const SshSftpAttributes({
    required this.type,
    required this.size,
    required this.modifyTime,
    required this.permissions,
  });

  final SshSftpEntryType type;
  final int? size;
  final DateTime? modifyTime;
  final SshSftpPermissions? permissions;
}

class SshSftpName {
  const SshSftpName({required this.filename, required this.attributes});

  final String filename;
  final SshSftpAttributes attributes;
}

class RemoteMissing implements Exception {
  const RemoteMissing();
}

abstract interface class SshSftpClient {
  Future<String> absolute(String path);
  Future<List<SshSftpName>> listDirectory(String path);
  Future<SshSftpAttributes> stat(String path, {bool followLink = true});
  Future<void> createDirectory(String path);
  Future<void> rename(String oldPath, String newPath);
  Future<void> removeFile(String path);
  Future<void> removeDirectory(String path);
  Future<String> readLink(String path);
  Future<void> createLink({
    required String linkPath,
    required String targetPath,
  });
  Future<void> setPermissions(String path, int mode);
  Future<Uint8List> readFileBytes(String path);
  Future<void> writeFileBytes(
    String path,
    Uint8List bytes, {
    bool truncate = true,
    bool exclusive = false,
  });
  Future<void> writeFileStream(
    String path,
    Stream<Uint8List> chunks, {
    bool truncate = true,
    bool exclusive = false,
  });
  Stream<Uint8List> readFileStream(String path, {int? length, int offset});
  Future<void> close();
}

abstract interface class SshShellSession {
  Stream<Uint8List> get stdout;
  Stream<Uint8List> get stderr;
  StreamSink<Uint8List> get stdin;
  Future<void> get done;
  void resize({required int columns, required int rows});
  void close();
}

abstract interface class SshPortForward {
  String get host;
  int get port;
  bool get isClosed;
  Future<void> get done;
  Future<void> close();
}

abstract interface class SshConnection {
  Future<void> get authenticated;
  Future<void> get done;
  bool get isClosed;
  Future<SshSftpClient> openSftpClient();
  Future<SshShellSession> openShell({int columns = 120, int rows = 40});
  Future<SshPortForward> forwardLocalPort({
    required String remoteHost,
    required int remotePort,
    required String bindHost,
    required int bindPort,
  });
  Future<SshPortForward> forwardRemotePort({
    required String localHost,
    required int localPort,
    required String bindHost,
    required int bindPort,
  });
  Future<SshPortForward> forwardDynamic({
    required String bindHost,
    required int bindPort,
  });
  void close();
}

abstract interface class SshConnectionFactory {
  Future<SshConnection> open(SshConnectionRequest request);
}
