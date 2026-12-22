import 'dart:async';

import '../../../../core/errors/app_error.dart';

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../../../../core/utils/opaque_id.dart';
import '../../../sessions/domain/repositories/ssh_session_manager.dart';
import '../../../sessions/domain/services/ssh_connection_factory.dart';
import '../../domain/entities/transfer_task.dart';
import '../../domain/repositories/transfer_tasks_repository.dart';

class PlannedTransfer {
  const PlannedTransfer({
    required this.direction,
    required this.localLocation,
    required this.remotePath,
    required this.totalBytes,
    required this.sourceSignature,
    this.partialLocation,
  });

  final TransferDirection direction;
  final String localLocation;
  final String remotePath;
  final String? partialLocation;
  final int? totalBytes;
  final String? sourceSignature;
}

class TransferQueueManager {
  TransferQueueManager(this._repository, this._sessionManager);

  final TransferTasksRepository _repository;
  final SshSessionManager _sessionManager;
  final _localPath = p.context;
  final _posix = p.posix;
  final _cancelRequested = <String>{};

  bool _isProcessing = false;

  Stream<List<TransferTask>> watchTasks() => _repository.watchAll();

  Future<void> cancel(String taskId) async {
    _cancelRequested.add(taskId);
    await _repository.updateState(id: taskId, state: TransferState.cancelling);
  }

  Future<void> retry(String taskId, {required String sessionId}) async {
    final existing = await _repository.getById(taskId);
    if (existing == null) return;
    await _repository.save(
      existing.copyWith(
        confirmedBytes: 0,
        totalBytes: existing.totalBytes,
        state: TransferState.pending,
        clearError: true,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
    unawaited(_drainQueue(sessionId: sessionId));
  }

  Future<void> enqueueUploads({
    required String sessionId,
    required String profileId,
    required String hostFingerprint,
    required Iterable<String> localPaths,
    required String remoteDirectory,
    TransferConflictPolicy conflictPolicy = TransferConflictPolicy.ask,
  }) async {
    final tasks = <TransferTask>[];

    for (final sourcePath in localPaths) {
      final entity = FileSystemEntity.typeSync(sourcePath, followLinks: false);
      if (entity == FileSystemEntityType.file) {
        final targetPath = _posix.join(
          remoteDirectory,
          _localPath.basename(sourcePath),
        );
        final size = await File(sourcePath).length();
        tasks.add(
          TransferTask(
            id: newOpaqueId('transfer'),
            batchId: '',
            profileId: profileId,
            hostFingerprint: hostFingerprint,
            direction: TransferDirection.upload,
            localLocation: sourcePath,
            remotePath: targetPath,
            partialLocation: '$targetPath.establissh.part',
            sourceSignature: jsonEncode({
              'size': size,
              'modifiedAt': (await File(
                sourcePath,
              ).stat()).modified.toUtc().millisecondsSinceEpoch,
            }),
            destinationSignature: null,
            totalBytes: size,
            confirmedBytes: 0,
            state: TransferState.pending,
            conflictPolicy: conflictPolicy,
            errorCode: null,
            updatedAt: DateTime.now().toUtc(),
          ),
        );
        continue;
      }

      if (entity == FileSystemEntityType.directory) {
        await for (final file in Directory(
          sourcePath,
        ).list(recursive: true, followLinks: false)) {
          if (file is! File) continue;
          final relative = _localPath.relative(file.path, from: sourcePath);
          final remoteTarget = _posix.join(
            remoteDirectory,
            _localPath.basename(sourcePath),
            relative.split(_localPath.separator).join('/'),
          );
          final stat = await file.stat();
          tasks.add(
            TransferTask(
              id: newOpaqueId('transfer'),
              batchId: '',
              profileId: profileId,
              hostFingerprint: hostFingerprint,
              direction: TransferDirection.upload,
              localLocation: file.path,
              remotePath: remoteTarget,
              partialLocation: '$remoteTarget.establissh.part',
              sourceSignature: jsonEncode({
                'size': stat.size,
                'modifiedAt': stat.modified.toUtc().millisecondsSinceEpoch,
              }),
              destinationSignature: null,
              totalBytes: stat.size,
              confirmedBytes: 0,
              state: TransferState.pending,
              conflictPolicy: conflictPolicy,
              errorCode: null,
              updatedAt: DateTime.now().toUtc(),
            ),
          );
        }
      }
    }

    await _persistAndStart(sessionId: sessionId, tasks: tasks);
  }

  Future<void> enqueueDownloads({
    required String sessionId,
    required String profileId,
    required String hostFingerprint,
    required Iterable<String> remotePaths,
    required String localDirectory,
    TransferConflictPolicy conflictPolicy = TransferConflictPolicy.ask,
  }) async {
    final tasks = <TransferTask>[];

    await _sessionManager.withSftpClient(sessionId, (client) async {
      for (final remotePath in remotePaths) {
        final attrs = await client.stat(remotePath, followLink: false);
        final remoteName = _posix.basename(remotePath);
        if (attrs.type == SshSftpEntryType.file) {
          tasks.add(
            TransferTask(
              id: newOpaqueId('transfer'),
              batchId: '',
              profileId: profileId,
              hostFingerprint: hostFingerprint,
              direction: TransferDirection.download,
              localLocation: _localPath.join(localDirectory, remoteName),
              remotePath: remotePath,
              partialLocation: _localPath.join(
                localDirectory,
                '$remoteName.establissh.part',
              ),
              sourceSignature: jsonEncode({
                'size': attrs.size,
                'modifiedAt': attrs.modifyTime?.millisecondsSinceEpoch,
              }),
              destinationSignature: null,
              totalBytes: attrs.size,
              confirmedBytes: 0,
              state: TransferState.pending,
              conflictPolicy: conflictPolicy,
              errorCode: null,
              updatedAt: DateTime.now().toUtc(),
            ),
          );
          continue;
        }

        if (attrs.type == SshSftpEntryType.directory) {
          await _collectRemoteFilesRecursively(
            client: client,
            remoteBase: remotePath,
            localDirectory: localDirectory,
            tasks: tasks,
            profileId: profileId,
            hostFingerprint: hostFingerprint,
            conflictPolicy: conflictPolicy,
            now: DateTime.now().toUtc(),
          );
        }
      }
    });

    await _persistAndStart(sessionId: sessionId, tasks: tasks);
  }

  Future<String> enqueuePlannedTransfers({
    required String sessionId,
    required String profileId,
    required String hostFingerprint,
    required Iterable<PlannedTransfer> transfers,
    TransferConflictPolicy conflictPolicy = TransferConflictPolicy.ask,
  }) async {
    final tasks = <TransferTask>[];
    for (final item in transfers) {
      final now = DateTime.now().toUtc();
      tasks.add(
        TransferTask(
          id: newOpaqueId('transfer'),
          batchId: '',
          profileId: profileId,
          hostFingerprint: hostFingerprint,
          direction: item.direction,
          localLocation: item.localLocation,
          remotePath: item.remotePath,
          partialLocation:
              item.partialLocation ?? _defaultPartialLocation(item),
          sourceSignature: item.sourceSignature,
          destinationSignature: null,
          totalBytes: item.totalBytes,
          confirmedBytes: 0,
          state: TransferState.pending,
          conflictPolicy: conflictPolicy,
          errorCode: null,
          updatedAt: now,
        ),
      );
    }
    return _persistAndStart(sessionId: sessionId, tasks: tasks);
  }

  Future<void> _collectRemoteFilesRecursively({
    required SshSftpClient client,
    required String remoteBase,
    required String localDirectory,
    required List<TransferTask> tasks,
    required String profileId,
    required String hostFingerprint,
    required TransferConflictPolicy conflictPolicy,
    required DateTime now,
  }) async {
    final children = await client.listDirectory(remoteBase);
    for (final child in children) {
      if (child.filename == '.' || child.filename == '..') continue;
      final childRemotePath = _posix.join(remoteBase, child.filename);
      final relativePath = _posix.relative(
        childRemotePath,
        from: _posix.dirname(remoteBase),
      );
      final localTarget = _localPath.join(
        localDirectory,
        relativePath.split('/').join(_localPath.separator),
      );

      if (child.attributes.type == SshSftpEntryType.directory) {
        await _collectRemoteFilesRecursively(
          client: client,
          remoteBase: childRemotePath,
          localDirectory: localDirectory,
          tasks: tasks,
          profileId: profileId,
          hostFingerprint: hostFingerprint,
          conflictPolicy: conflictPolicy,
          now: now,
        );
        continue;
      }

      if (child.attributes.type == SshSftpEntryType.file) {
        final partial = '$localTarget.establissh.part';
        tasks.add(
          TransferTask(
            id: newOpaqueId('transfer'),
            batchId: '',
            profileId: profileId,
            hostFingerprint: hostFingerprint,
            direction: TransferDirection.download,
            localLocation: localTarget,
            remotePath: childRemotePath,
            partialLocation: partial,
            sourceSignature: jsonEncode({
              'size': child.attributes.size,
              'modifiedAt': child.attributes.modifyTime?.millisecondsSinceEpoch,
            }),
            destinationSignature: null,
            totalBytes: child.attributes.size,
            confirmedBytes: 0,
            state: TransferState.pending,
            conflictPolicy: conflictPolicy,
            errorCode: null,
            updatedAt: now,
          ),
        );
      }
    }
  }

  Future<String> _persistAndStart({
    required String sessionId,
    required List<TransferTask> tasks,
  }) async {
    final batchId = newOpaqueId('batch');
    final normalized = tasks
        .map(
          (task) => TransferTask(
            id: task.id,
            batchId: batchId,
            profileId: task.profileId,
            hostFingerprint: task.hostFingerprint,
            direction: task.direction,
            localLocation: task.localLocation,
            remotePath: task.remotePath,
            partialLocation: task.partialLocation,
            sourceSignature: task.sourceSignature,
            destinationSignature: task.destinationSignature,
            totalBytes: task.totalBytes,
            confirmedBytes: task.confirmedBytes,
            state: task.state,
            conflictPolicy: task.conflictPolicy,
            errorCode: task.errorCode,
            updatedAt: task.updatedAt,
          ),
        )
        .toList(growable: false);
    await _repository.saveAll(normalized);
    unawaited(_drainQueue(sessionId: sessionId));
    return batchId;
  }

  String _defaultPartialLocation(PlannedTransfer item) {
    if (item.direction == TransferDirection.upload) {
      return '${item.remotePath}.establissh.part';
    }
    return '${item.localLocation}.establissh.part';
  }

  Future<void> _drainQueue({required String sessionId}) async {
    if (_isProcessing) return;
    _isProcessing = true;
    try {
      final session = _sessionManager.getSession(sessionId);
      if (session == null) return;
      while (true) {
        final pending = await _nextPendingTask(profileId: session.profileId);
        if (pending == null) break;
        await _runTask(sessionId, pending);
      }
    } finally {
      _isProcessing = false;
    }
  }

  Future<TransferTask?> _nextPendingTask({required String profileId}) async {
    final list = await _repository.watchAll().first;
    for (final item in list) {
      if (item.profileId != profileId) continue;
      if (item.state == TransferState.pending ||
          item.state == TransferState.failed ||
          item.state == TransferState.attention) {
        return item;
      }
    }
    return null;
  }

  Future<void> _runTask(String sessionId, TransferTask task) async {
    await _repository.updateState(
      id: task.id,
      state: TransferState.preparing,
      clearError: true,
    );
    try {
      await _repository.updateState(id: task.id, state: TransferState.running);
      if (task.direction == TransferDirection.upload) {
        await _uploadFile(sessionId, task);
      } else {
        await _downloadFile(sessionId, task);
      }
      if (_cancelRequested.remove(task.id)) {
        await _repository.updateState(
          id: task.id,
          state: TransferState.cancelled,
        );
      } else {
        await _repository.updateState(
          id: task.id,
          state: TransferState.completed,
        );
      }
    } catch (error) {
      final state = _cancelRequested.remove(task.id)
          ? TransferState.cancelled
          : TransferState.failed;
      await _repository.updateState(
        id: task.id,
        state: state,
        errorCode: error is PermissionDenied
            ? 'permission_denied'
            : 'transfer_failed',
      );
    }
  }

  Future<void> _uploadFile(String sessionId, TransferTask task) async {
    final source = File(task.localLocation);
    if (!await source.exists()) {
      throw StateError('El origen local no existe: ${task.localLocation}');
    }
    final stat = await source.stat();
    final total = stat.size;
    await _repository.updateProgress(
      id: task.id,
      confirmedBytes: 0,
      totalBytes: total,
      state: TransferState.running,
      clearError: true,
    );

    await _sessionManager.withSftpClient(sessionId, (client) async {
      await _ensureRemoteDirectory(client, _posix.dirname(task.remotePath));
      final stream = source.openRead();
      var confirmed = 0;
      final progress = stream.transform(
        StreamTransformer<List<int>, Uint8List>.fromHandlers(
          handleData: (chunk, sink) {
            confirmed += chunk.length;
            sink.add(Uint8List.fromList(chunk));
          },
        ),
      );
      await client.writeFileStream(task.partialLocation!, progress);
      if (_cancelRequested.contains(task.id)) {
        return;
      }
      await client.rename(task.partialLocation!, task.remotePath);
      await _repository.updateProgress(
        id: task.id,
        confirmedBytes: confirmed,
        totalBytes: total,
      );
    });
  }

  Future<void> _downloadFile(String sessionId, TransferTask task) async {
    final localFile = File(
      task.partialLocation ?? '${task.localLocation}.part',
    );
    await localFile.parent.create(recursive: true);

    await _sessionManager.withSftpClient(sessionId, (client) async {
      final attrs = await client.stat(task.remotePath, followLink: false);
      final total = attrs.size;
      var confirmed = 0;
      await _repository.updateProgress(
        id: task.id,
        confirmedBytes: 0,
        totalBytes: total,
        state: TransferState.running,
        clearError: true,
      );
      final sink = localFile.openWrite(mode: FileMode.writeOnly);
      try {
        await for (final chunk in client.readFileStream(task.remotePath)) {
          if (_cancelRequested.contains(task.id)) {
            break;
          }
          confirmed += chunk.length;
          sink.add(chunk);
          await _repository.updateProgress(
            id: task.id,
            confirmedBytes: confirmed,
            totalBytes: total,
          );
        }
      } finally {
        await sink.close();
      }
      if (_cancelRequested.contains(task.id)) {
        return;
      }
      final target = File(task.localLocation);
      await target.parent.create(recursive: true);
      await localFile.rename(task.localLocation);
    });
  }

  Future<void> _ensureRemoteDirectory(SshSftpClient client, String path) async {
    if (path.isEmpty || path == '/' || path == '.') return;
    final segments = path.split('/').where((part) => part.isNotEmpty).toList();
    var current = path.startsWith('/') ? '/' : '';
    for (final segment in segments) {
      current = current == '/' ? '/$segment' : _posix.join(current, segment);
      try {
        final stat = await client.stat(current, followLink: false);
        if (stat.type != SshSftpEntryType.directory) {
          throw StateError('La ruta remota no es carpeta: $current');
        }
      } catch (_) {
        try {
          await client.createDirectory(current);
        } catch (_) {}
      }
    }
  }
}
