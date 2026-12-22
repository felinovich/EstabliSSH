import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dartssh2/dartssh2.dart';

import '../../domain/services/ssh_connection_factory.dart';

class DartSshConnectionFactory implements SshConnectionFactory {
  const DartSshConnectionFactory();

  @override
  Future<SshConnection> open(SshConnectionRequest request) async {
    final keyPairs = <SSHKeyPair>[];
    for (final credential in request.privateKeys) {
      final parsed = SSHKeyPair.fromPem(
        credential.privateKeyPem,
        credential.passphrase,
      );
      keyPairs.addAll(parsed);
    }

    final socket = await SSHSocket.connect(
      request.host,
      request.port,
      timeout: request.connectionTimeout,
    );

    final client = SSHClient(
      socket,
      username: request.username,
      handshakeTimeout: request.handshakeTimeout,
      authTimeout: request.authenticationTimeout,
      identities: keyPairs.isEmpty ? null : keyPairs,
      onVerifyHostKey: (type, fingerprintBytes) async {
        return request.verifyHostKey(
          algorithm: type,
          fingerprint: utf8.decode(fingerprintBytes),
        );
      },
      onPasswordRequest: request.passwordRequest,
      onUserInfoRequest: request.keyboardInteractiveRequest == null
          ? null
          : (requestInfo) {
              return request.keyboardInteractiveRequest!(
                title: requestInfo.name,
                instruction: requestInfo.instruction,
                prompts: requestInfo.prompts
                    .map(
                      (item) => SshKeyboardQuestion(
                        text: item.promptText,
                        echo: item.echo,
                      ),
                    )
                    .toList(growable: false),
              );
            },
    );

    return _DartSshConnection(client);
  }
}

class _DartSshConnection implements SshConnection {
  _DartSshConnection(this._client);

  final SSHClient _client;

  @override
  Future<void> get authenticated => _client.authenticated;

  @override
  Future<void> get done => _client.done;

  @override
  bool get isClosed => _client.isClosed;

  @override
  Future<SshSftpClient> openSftpClient() async {
    final client = await _client.sftp();
    return _DartSshSftpClient(client);
  }

  @override
  Future<SshShellSession> openShell({int columns = 120, int rows = 40}) async {
    final session = await _client.shell(
      pty: SSHPtyConfig(width: columns, height: rows),
    );
    return _DartSshShellSession(session);
  }

  @override
  Future<SshPortForward> forwardLocalPort({
    required String remoteHost,
    required int remotePort,
    required String bindHost,
    required int bindPort,
  }) async {
    final server = await ServerSocket.bind(bindHost, bindPort);
    final closeables = <Future<void> Function()>[];

    final subscription = server.listen((socket) async {
      try {
        final channel = await _client.forwardLocal(
          remoteHost,
          remotePort,
          localHost: socket.address.host,
          localPort: socket.port,
        );
        closeables.add(() async {
          await channel.close();
        });
        closeables.add(() async {
          await socket.close();
        });
        unawaited(channel.stream.cast<List<int>>().pipe(socket));
        unawaited(socket.cast<List<int>>().pipe(channel.sink));
      } catch (_) {
        await socket.close();
      }
    });

    return _SocketBasedPortForward(
      host: server.address.address,
      port: server.port,
      onClose: () async {
        await subscription.cancel();
        for (final closer in closeables) {
          await closer();
        }
        await server.close();
      },
      connectionDone: _client.done,
    );
  }

  @override
  Future<SshPortForward> forwardRemotePort({
    required String localHost,
    required int localPort,
    required String bindHost,
    required int bindPort,
  }) async {
    final remoteForward = await _client.forwardRemote(
      host: bindHost,
      port: bindPort,
    );
    if (remoteForward == null) {
      throw StateError('El servidor rechazó la redirección remota solicitada.');
    }

    final closeables = <Future<void> Function()>[];
    final subscription = remoteForward.connections.listen((channel) async {
      try {
        final socket = await Socket.connect(localHost, localPort);
        closeables.add(() async {
          await channel.close();
        });
        closeables.add(() async {
          await socket.close();
        });
        unawaited(channel.stream.cast<List<int>>().pipe(socket));
        unawaited(socket.cast<List<int>>().pipe(channel.sink));
      } catch (_) {
        await channel.close();
      }
    });

    return _SocketBasedPortForward(
      host: remoteForward.host,
      port: remoteForward.port,
      onClose: () async {
        await subscription.cancel();
        for (final closer in closeables) {
          await closer();
        }
        remoteForward.close();
      },
      connectionDone: _client.done,
    );
  }

  @override
  Future<SshPortForward> forwardDynamic({
    required String bindHost,
    required int bindPort,
  }) async {
    final forward = await _client.forwardDynamic(
      bindHost: bindHost,
      bindPort: bindPort,
    );
    return _DynamicPortForward(forward, _client.done);
  }

  @override
  void close() => _client.close();
}

class _DartSshSftpClient implements SshSftpClient {
  _DartSshSftpClient(this._client);

  final SftpClient _client;

  @override
  Future<String> absolute(String path) => _client.absolute(path);

  @override
  Future<List<SshSftpName>> listDirectory(String path) async {
    final names = await _client.listdir(path);
    return names
        .map(
          (item) => SshSftpName(
            filename: item.filename,
            attributes: _toAttributes(item.attr),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<SshSftpAttributes> stat(String path, {bool followLink = true}) async {
    try {
      return _toAttributes(await _client.stat(path, followLink: followLink));
    } on SftpStatusError catch (error) {
      if (error.code == SftpStatusCode.noSuchFile) throw const RemoteMissing();
      rethrow;
    }
  }

  @override
  Future<void> createDirectory(String path) => _client.mkdir(path);

  @override
  Future<void> rename(String oldPath, String newPath) =>
      _client.rename(oldPath, newPath);

  @override
  Future<void> removeFile(String path) => _client.remove(path);

  @override
  Future<void> removeDirectory(String path) => _client.rmdir(path);

  @override
  Future<String> readLink(String path) => _client.readlink(path);

  @override
  Future<void> createLink({
    required String linkPath,
    required String targetPath,
  }) => _client.link(linkPath, targetPath);

  @override
  Future<void> setPermissions(String path, int mode) =>
      _client.setStat(path, SftpFileAttrs(mode: SftpFileMode.value(mode)));

  @override
  Future<Uint8List> readFileBytes(String path) async {
    final file = await _client.open(path, mode: SftpFileOpenMode.read);
    try {
      return await file.readBytes();
    } finally {
      await file.close();
    }
  }

  @override
  Stream<Uint8List> readFileStream(
    String path, {
    int? length,
    int offset = 0,
  }) async* {
    final file = await _client.open(path, mode: SftpFileOpenMode.read);
    try {
      yield* file.read(length: length, offset: offset);
    } finally {
      await file.close();
    }
  }

  @override
  Future<void> writeFileBytes(
    String path,
    Uint8List bytes, {
    bool truncate = true,
    bool exclusive = false,
  }) async {
    final mode = exclusive
        ? (SftpFileOpenMode.create |
              SftpFileOpenMode.write |
              SftpFileOpenMode.exclusive)
        : truncate
        ? (SftpFileOpenMode.create |
              SftpFileOpenMode.write |
              SftpFileOpenMode.truncate)
        : (SftpFileOpenMode.create | SftpFileOpenMode.write);
    final file = await _client.open(path, mode: mode);
    try {
      await file.writeBytes(bytes);
    } finally {
      await file.close();
    }
  }

  @override
  Future<void> writeFileStream(
    String path,
    Stream<Uint8List> chunks, {
    bool truncate = true,
    bool exclusive = false,
  }) async {
    final mode = exclusive
        ? (SftpFileOpenMode.create |
              SftpFileOpenMode.write |
              SftpFileOpenMode.exclusive)
        : truncate
        ? (SftpFileOpenMode.create |
              SftpFileOpenMode.write |
              SftpFileOpenMode.truncate)
        : (SftpFileOpenMode.create | SftpFileOpenMode.write);
    final file = await _client.open(path, mode: mode);
    try {
      await file.write(chunks).done;
    } finally {
      await file.close();
    }
  }

  @override
  Future<void> close() => _client.close();

  SshSftpAttributes _toAttributes(SftpFileAttrs attrs) {
    return SshSftpAttributes(
      type: _toType(attrs.mode?.type),
      size: attrs.size,
      modifyTime: attrs.modifyTime == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              attrs.modifyTime! * 1000,
              isUtc: true,
            ),
      permissions: attrs.mode == null
          ? null
          : SshSftpPermissions(attrs.mode!.value),
    );
  }

  SshSftpEntryType _toType(SftpFileType? type) {
    switch (type) {
      case SftpFileType.regularFile:
        return SshSftpEntryType.file;
      case SftpFileType.directory:
        return SshSftpEntryType.directory;
      case SftpFileType.symbolicLink:
        return SshSftpEntryType.symlink;
      case SftpFileType.blockDevice:
      case SftpFileType.characterDevice:
      case SftpFileType.pipe:
      case SftpFileType.socket:
      case SftpFileType.whiteout:
      case SftpFileType.unknown:
      case null:
        return SshSftpEntryType.other;
    }
  }
}

class _DartSshShellSession implements SshShellSession {
  _DartSshShellSession(this._session);

  final SSHSession _session;

  @override
  StreamSink<Uint8List> get stdin => _session.stdin;

  @override
  Stream<Uint8List> get stderr => _session.stderr;

  @override
  Stream<Uint8List> get stdout => _session.stdout;

  @override
  Future<void> get done => _session.done;

  @override
  void close() => _session.close();

  @override
  void resize({required int columns, required int rows}) {
    _session.resizeTerminal(columns, rows);
  }
}

class _DynamicPortForward implements SshPortForward {
  _DynamicPortForward(this._forward, Future<void> connectionDone) {
    unawaited(
      connectionDone.whenComplete(() {
        _isClosed = true;
        if (!_done.isCompleted) {
          _done.complete();
        }
      }),
    );
  }

  final SSHDynamicForward _forward;
  final Completer<void> _done = Completer<void>();
  bool _isClosed = false;

  @override
  Future<void> close() async {
    if (_isClosed) return;
    _isClosed = true;
    await _forward.close();
    if (!_done.isCompleted) {
      _done.complete();
    }
  }

  @override
  Future<void> get done => _done.future;

  @override
  String get host => _forward.host;

  @override
  bool get isClosed => _isClosed || _forward.isClosed;

  @override
  int get port => _forward.port;
}

class _SocketBasedPortForward implements SshPortForward {
  _SocketBasedPortForward({
    required this.host,
    required this.port,
    required this._onClose,
    required Future<void> connectionDone,
  }) {
    unawaited(
      connectionDone.whenComplete(() {
        _isClosed = true;
        if (!_done.isCompleted) {
          _done.complete();
        }
      }),
    );
  }

  final Future<void> Function() _onClose;
  final Completer<void> _done = Completer<void>();
  bool _isClosed = false;

  @override
  final String host;

  @override
  final int port;

  @override
  Future<void> close() async {
    if (_isClosed) return;
    _isClosed = true;
    await _onClose();
    if (!_done.isCompleted) {
      _done.complete();
    }
  }

  @override
  Future<void> get done => _done.future;

  @override
  bool get isClosed => _isClosed;
}
