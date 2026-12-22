import 'dart:io';
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:establissh/core/filesystem/directory_listing.dart';
import 'package:establissh/core/filesystem/file_entry.dart';
import 'package:establissh/core/filesystem/file_list_options.dart';
import 'package:establissh/core/filesystem/file_system_capabilities.dart';
import 'package:establissh/features/local_files/domain/repositories/local_file_system.dart';
import 'package:establissh/features/remote_files/domain/repositories/remote_file_system.dart';
import 'package:establissh/features/sessions/domain/entities/ssh_session.dart';
import 'package:establissh/features/sessions/domain/repositories/ssh_session_manager.dart';
import 'package:establissh/features/sessions/domain/services/ssh_connection_factory.dart';
import 'package:establissh/features/synchronization/application/services/sync_service.dart';
import 'package:establissh/features/synchronization/domain/entities/sync_models.dart';
import 'package:establissh/features/transfers/application/services/transfer_queue_manager.dart';
import 'package:establissh/features/transfers/domain/entities/transfer_task.dart';
import 'package:establissh/features/transfers/domain/repositories/transfer_tasks_repository.dart';

void main() {
  test('escenario obligatorio: conserva idéntico, copia nuevo, detecta conflicto post-vista previa y conserva exclusivo destino', () async {
    final local = _FakeLocalFileSystem({
      '/local/same.txt': _file('/local/same.txt', 10, 1000),
      '/local/new.txt': _file('/local/new.txt', 5, 1100),
      '/local/changed.txt': _file('/local/changed.txt', 20, 1200),
    });
    final remote = _FakeRemoteFileSystem({
      '/remote/same.txt': _file('/remote/same.txt', 10, 1000),
      '/remote/changed.txt': _file('/remote/changed.txt', 15, 1200),
      '/remote/only-dest.txt': _file('/remote/only-dest.txt', 1, 900),
    });
    final sessions = _FakeSyncSessionManager();
    final transfers = _CaptureTransferQueueManager();
    final service = SyncService(local, remote, sessions, transfers);

    final plan = await service.buildPlan(
      sessionId: 'session-1',
      configuration: const SyncConfiguration(
        localRoot: '/local',
        remoteRoot: '/remote',
        direction: SyncDirection.localToRemote,
        includeSubdirectories: true,
        includeHidden: true,
        conflictPolicy: SyncConflictPolicy.ask,
        includePatterns: [],
        excludePatterns: [],
      ),
    );

    final same = plan.entries.firstWhere(
      (item) => item.relativePath == 'same.txt',
    );
    final fresh = plan.entries.firstWhere(
      (item) => item.relativePath == 'new.txt',
    );
    final changed = plan.entries.firstWhere(
      (item) => item.relativePath == 'changed.txt',
    );
    final onlyDest = plan.entries.firstWhere(
      (item) => item.relativePath == 'only-dest.txt',
    );
    expect(same.action, SyncAction.keep);
    expect(fresh.action, SyncAction.copyFile);
    expect(changed.action, SyncAction.updateFile);
    expect(onlyDest.action, SyncAction.keep);
    expect(remote.createdDirectories, isEmpty);
    expect(transfers.capturedTransfers, isEmpty);

    // Cambio posterior a la vista previa para forzar conflicto.
    remote.files['/remote/changed.txt'] = _file(
      '/remote/changed.txt',
      99,
      1300,
    );

    final result = await service.executePlan(
      sessionId: 'session-1',
      plan: plan,
    );
    expect(result.conflicts, 1);
    expect(result.queuedTransfers, 1);
    expect(transfers.capturedTransfers.single.remotePath, '/remote/new.txt');
    expect(remote.files.containsKey('/remote/only-dest.txt'), isTrue);
  });
}

class _FakeLocalFileSystem implements LocalFileSystem {
  _FakeLocalFileSystem(this.files);

  final Map<String, FileEntry> files;

  @override
  FileSystemCapabilities capabilities() => const FileSystemCapabilities(
    supportsPermissions: false,
    supportsSymlinks: true,
    supportsRename: true,
    supportsMove: true,
    supportsDelete: true,
  );

  @override
  Future<void> createDirectory({
    required String parentPath,
    required String name,
  }) async {
    final path = '$parentPath/$name';
    files[path] = FileEntry(
      name: name,
      path: path,
      type: FileEntryType.directory,
      size: null,
      modifiedAt: DateTime.now().toUtc(),
      isHidden: false,
      permissions: const FilePermissions(mode: 0x1ED),
    );
  }

  @override
  Future<void> delete({required String path, required bool recursive}) async {}

  @override
  Future<DirectoryListing> listDirectory(
    String path,
    FileListOptions options,
  ) async {
    final entries = files.values
        .where(
          (item) =>
              item.path.startsWith('$path/') && !_hasNested(path, item.path),
        )
        .toList(growable: false);
    return DirectoryListing(
      path: path,
      entries: entries,
      loadedAt: DateTime.now().toUtc(),
    );
  }

  bool _hasNested(String root, String fullPath) {
    final relative = fullPath.substring(root.length + 1);
    return relative.contains('/');
  }

  @override
  Future<void> move({
    required String path,
    required String targetDirectory,
  }) async {}

  @override
  String parentOf(String path) =>
      path.split('/').where((part) => part.isNotEmpty).length <= 1
      ? path
      : path.substring(0, path.lastIndexOf('/'));

  @override
  Future<void> rename({required String path, required String newName}) async {}

  @override
  Future<String> resolveInitialDirectory() async => '/local';

  @override
  Future<void> setPermissions({
    required String path,
    required int mode,
  }) async {}

  @override
  Future<FileEntry> stat(String path, {bool followLink = false}) async {
    final entry = files[path];
    if (entry == null) {
      throw const FileSystemException('missing');
    }
    return entry;
  }
}

class _FakeRemoteFileSystem implements RemoteFileSystem {
  _FakeRemoteFileSystem(this.files);

  final Map<String, FileEntry> files;
  final List<String> createdDirectories = <String>[];

  @override
  FileSystemCapabilities capabilities() => const FileSystemCapabilities(
    supportsPermissions: true,
    supportsSymlinks: true,
    supportsRename: true,
    supportsMove: true,
    supportsDelete: true,
  );

  @override
  Future<void> createDirectory({
    required String sessionId,
    required String parentPath,
    required String name,
  }) async {
    final path = '$parentPath/$name';
    createdDirectories.add(path);
    files[path] = FileEntry(
      name: name,
      path: path,
      type: FileEntryType.directory,
      size: null,
      modifiedAt: DateTime.now().toUtc(),
      isHidden: false,
      permissions: const FilePermissions(mode: 0x1ED),
    );
  }

  @override
  Future<void> createLink({
    required String sessionId,
    required String linkPath,
    required String targetPath,
  }) async {}

  @override
  Future<void> delete({
    required String sessionId,
    required String path,
    required FileEntryType type,
  }) async {}

  @override
  Future<DirectoryListing> listDirectory({
    required String sessionId,
    required String path,
    required FileListOptions options,
  }) async {
    final entries = files.values
        .where(
          (item) =>
              item.path.startsWith('$path/') && !_hasNested(path, item.path),
        )
        .toList(growable: false);
    return DirectoryListing(
      path: path,
      entries: entries,
      loadedAt: DateTime.now().toUtc(),
    );
  }

  bool _hasNested(String root, String fullPath) {
    final relative = fullPath.substring(root.length + 1);
    return relative.contains('/');
  }

  @override
  Future<void> move({
    required String sessionId,
    required String path,
    required String targetDirectory,
  }) async {}

  @override
  String parentOf(String path) =>
      path.split('/').where((part) => part.isNotEmpty).length <= 1
      ? path
      : path.substring(0, path.lastIndexOf('/'));

  @override
  Future<String> readLink({
    required String sessionId,
    required String path,
  }) async => path;

  @override
  Future<void> rename({
    required String sessionId,
    required String path,
    required String newName,
  }) async {}

  @override
  Future<String> resolveInitialDirectory({
    required String sessionId,
    String? preferredPath,
  }) async => preferredPath ?? '/remote';

  @override
  Future<void> setPermissions({
    required String sessionId,
    required String path,
    required int mode,
  }) async {}

  @override
  Future<FileEntry> stat({
    required String sessionId,
    required String path,
    bool followLink = false,
  }) async {
    final entry = files[path];
    if (entry == null) {
      throw const FileSystemException('missing');
    }
    return entry;
  }
}

class _FakeSyncSessionManager implements SshSessionManager {
  final _session = SshSession(
    hostFingerprint: 'SHA256:test',
    id: 'session-1',
    profileId: 'profile-1',
    profileAlias: 'Main',
    host: 'server.local',
    port: 22,
    username: 'admin',
    state: SshSessionState.connected,
    createdAt: DateTime.now().toUtc(),
    updatedAt: DateTime.now().toUtc(),
  );

  @override
  Future<SshSession> connect(ConnectSessionInput input) =>
      throw UnimplementedError();
  @override
  Future<void> disconnect(String sessionId) => Future.value();
  @override
  Future<void> dispose() => Future.value();
  @override
  SshSession? getSession(String sessionId) =>
      _session.id == sessionId ? _session : null;
  @override
  Future<SshPortForward> openDynamicPortForward({
    required String sessionId,
    required String bindHost,
    required int bindPort,
  }) => throw UnimplementedError();
  @override
  Future<SshPortForward> openLocalPortForward({
    required String sessionId,
    required String remoteHost,
    required int remotePort,
    required String bindHost,
    required int bindPort,
  }) => throw UnimplementedError();
  @override
  Future<SshPortForward> openRemotePortForward({
    required String sessionId,
    required String localHost,
    required int localPort,
    required String bindHost,
    required int bindPort,
  }) => throw UnimplementedError();
  @override
  Future<SshSession> reconnect({
    required String sessionId,
    PasswordPrompt? passwordPrompt,
    KeyPassphrasePrompt? keyPassphrasePrompt,
    HostVerificationPromptHandler? hostVerificationPrompt,
    KeyboardInteractivePromptHandler? keyboardInteractivePrompt,
  }) => throw UnimplementedError();
  @override
  Stream<List<SshSession>> watchSessions() => Stream.value([_session]);
  @override
  Future<T> withSftpClient<T>(
    String sessionId,
    Future<T> Function(SshSftpClient client) action,
  ) => throw UnimplementedError();
  @override
  Future<SshShellSession> openShellSession(
    String sessionId, {
    int columns = 120,
    int rows = 40,
  }) => throw UnimplementedError();
}

class _CaptureTransferQueueManager extends TransferQueueManager {
  _CaptureTransferQueueManager()
    : super(_NoopTransferRepository(), _FakeSyncSessionManager());

  final List<PlannedTransfer> capturedTransfers = <PlannedTransfer>[];

  @override
  Future<String> enqueuePlannedTransfers({
    required String sessionId,
    required String profileId,
    required String hostFingerprint,
    required Iterable<PlannedTransfer> transfers,
    TransferConflictPolicy conflictPolicy = TransferConflictPolicy.ask,
  }) async {
    capturedTransfers.addAll(transfers);
    return 'batch-sync';
  }
}

class _NoopTransferRepository implements TransferTasksRepository {
  @override
  Future<TransferTask?> getById(String id) async => null;
  @override
  Future<void> save(TransferTask task) async {}
  @override
  Future<void> saveAll(Iterable<TransferTask> tasks) async {}
  @override
  Future<void> updateProgress({
    required String id,
    required int confirmedBytes,
    int? totalBytes,
    TransferState? state,
    String? errorCode,
    bool clearError = false,
  }) async {}
  @override
  Future<void> updateState({
    required String id,
    required TransferState state,
    String? errorCode,
    bool clearError = false,
  }) async {}
  @override
  Stream<List<TransferTask>> watchAll() =>
      const Stream<List<TransferTask>>.empty();
}

FileEntry _file(String path, int size, int modifiedMs) {
  return FileEntry(
    name: path.split('/').last,
    path: path,
    type: FileEntryType.file,
    size: size,
    modifiedAt: DateTime.fromMillisecondsSinceEpoch(modifiedMs, isUtc: true),
    isHidden: false,
    permissions: const FilePermissions(mode: 0x1A4),
  );
}
