import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../../../../core/filesystem/file_entry.dart';
import '../../../../core/filesystem/file_list_options.dart';
import '../../../local_files/domain/repositories/local_file_system.dart';
import '../../../remote_files/domain/repositories/remote_file_system.dart';
import '../../../sessions/domain/repositories/ssh_session_manager.dart';
import '../../../transfers/application/services/transfer_queue_manager.dart';
import '../../../transfers/domain/entities/transfer_task.dart';
import '../../domain/entities/sync_models.dart';

class SyncService {
  SyncService(
    this._localFileSystem,
    this._remoteFileSystem,
    this._sessionManager,
    this._transferQueueManager,
  );

  final LocalFileSystem _localFileSystem;
  final RemoteFileSystem _remoteFileSystem;
  final SshSessionManager _sessionManager;
  final TransferQueueManager _transferQueueManager;

  final _localPath = p.context;
  final _remotePath = p.posix;

  Future<SyncPlan> buildPlan({
    required String sessionId,
    required SyncConfiguration configuration,
  }) async {
    final sourceMap = configuration.direction == SyncDirection.localToRemote
        ? await _enumerateLocal(
            root: configuration.localRoot,
            configuration: configuration,
          )
        : await _enumerateRemote(
            sessionId: sessionId,
            root: configuration.remoteRoot,
            configuration: configuration,
          );
    final destinationMap =
        configuration.direction == SyncDirection.localToRemote
        ? await _enumerateRemote(
            sessionId: sessionId,
            root: configuration.remoteRoot,
            configuration: configuration,
          )
        : await _enumerateLocal(
            root: configuration.localRoot,
            configuration: configuration,
          );

    final allRelativePaths = <String>{
      ...sourceMap.keys,
      ...destinationMap.keys,
    }.toList(growable: false)..sort();

    final entries = <SyncEntry>[];
    for (final relativePath in allRelativePaths) {
      final source = sourceMap[relativePath];
      final destination = destinationMap[relativePath];
      final sourcePath = configuration.direction == SyncDirection.localToRemote
          ? _localPath.joinAll([
              configuration.localRoot,
              ..._remotePath.split(relativePath),
            ])
          : _remoteJoin(configuration.remoteRoot, relativePath);
      final destinationPath =
          configuration.direction == SyncDirection.localToRemote
          ? _remoteJoin(configuration.remoteRoot, relativePath)
          : _localPath.joinAll([
              configuration.localRoot,
              ..._remotePath.split(relativePath),
            ]);

      final kind = source?.kind ?? destination?.kind ?? SyncEntryKind.other;
      final classification = _classify(
        source: source,
        destination: destination,
      );
      entries.add(
        SyncEntry(
          id: relativePath,
          relativePath: relativePath,
          sourcePath: sourcePath,
          destinationPath: destinationPath,
          kind: kind,
          action: classification.action,
          reason: classification.reason,
          selected:
              classification.action != SyncAction.keep &&
              classification.action != SyncAction.exclude,
          size: source?.size,
          sourceEvidence: source?.toEvidence(),
          destinationEvidence: destination?.toEvidence(),
        ),
      );
    }

    return SyncPlan(
      configuration: configuration,
      entries: entries,
      generatedAt: DateTime.now().toUtc(),
    );
  }

  Future<SyncResult> executePlan({
    required String sessionId,
    required SyncPlan plan,
  }) async {
    final startedAt = DateTime.now();
    final session = _sessionManager.getSession(sessionId);
    if (session == null || !session.isActive) {
      throw StateError('sync_session_unavailable');
    }

    var createdDirectories = 0;
    var kept = 0;
    var excluded = 0;
    var conflicts = 0;
    var errors = 0;
    var bytesQueued = 0;
    final messages = <String>[];
    final transfers = <PlannedTransfer>[];

    for (final entry in plan.entries.where((item) => item.selected)) {
      final validation = await _revalidateEntry(
        sessionId: sessionId,
        plan: plan,
        entry: entry,
      );
      if (!validation.canProceed) {
        conflicts++;
        messages.add(validation.reason);
        continue;
      }

      switch (entry.action) {
        case SyncAction.createDirectory:
          try {
            await _createDirectory(
              plan.configuration.direction,
              sessionId,
              entry,
            );
            createdDirectories++;
          } catch (error) {
            errors++;
            messages.add('No se pudo crear ${entry.relativePath}');
          }
          break;
        case SyncAction.copyFile:
        case SyncAction.updateFile:
          transfers.add(
            PlannedTransfer(
              direction:
                  plan.configuration.direction == SyncDirection.localToRemote
                  ? TransferDirection.upload
                  : TransferDirection.download,
              localLocation:
                  plan.configuration.direction == SyncDirection.localToRemote
                  ? entry.sourcePath
                  : entry.destinationPath,
              remotePath:
                  plan.configuration.direction == SyncDirection.localToRemote
                  ? entry.destinationPath
                  : entry.sourcePath,
              totalBytes: entry.size,
              sourceSignature: entry.sourceEvidence == null
                  ? null
                  : jsonEncode({
                      'size': entry.sourceEvidence!.size,
                      'modifiedAt': entry.sourceEvidence!.modifiedAtMs,
                    }),
            ),
          );
          bytesQueued += entry.size ?? 0;
          break;
        case SyncAction.keep:
          kept++;
          break;
        case SyncAction.exclude:
          excluded++;
          break;
        case SyncAction.conflict:
        case SyncAction.unsupported:
          conflicts++;
          messages.add('Conflicto en ${entry.relativePath}: ${entry.reason}');
          break;
      }
    }

    String? batchId;
    if (transfers.isNotEmpty) {
      batchId = await _transferQueueManager.enqueuePlannedTransfers(
        sessionId: sessionId,
        profileId: session.profileId,
        hostFingerprint:
            session.hostFingerprint ?? (throw StateError('host_unverified')),
        transfers: transfers,
      );
    }

    return SyncResult(
      compared: plan.entries.length,
      queuedTransfers: transfers.length,
      createdDirectories: createdDirectories,
      kept: kept,
      excluded: excluded,
      conflicts: conflicts,
      errors: errors,
      cancelled: 0,
      bytesQueued: bytesQueued,
      duration: DateTime.now().difference(startedAt),
      messages: messages,
      batchId: batchId,
    );
  }

  Future<Map<String, _SyncNode>> _enumerateLocal({
    required String root,
    required SyncConfiguration configuration,
  }) async {
    final output = <String, _SyncNode>{};
    await _walkLocal(
      currentPath: root,
      root: root,
      configuration: configuration,
      output: output,
    );
    return output;
  }

  Future<void> _walkLocal({
    required String currentPath,
    required String root,
    required SyncConfiguration configuration,
    required Map<String, _SyncNode> output,
  }) async {
    final listing = await _localFileSystem.listDirectory(
      currentPath,
      FileListOptions(showHidden: configuration.includeHidden),
    );
    for (final entry in listing.entries) {
      if (entry.isSymlink) continue;
      final relativePath = _remotePath.joinAll(
        _localPath
            .split(_localPath.relative(entry.path, from: root))
            .map(safeDownloadName),
      );
      if (!_isIncluded(relativePath, configuration)) {
        continue;
      }
      output[relativePath] = _SyncNode.fromEntry(entry);
      if (entry.isDirectory && configuration.includeSubdirectories) {
        await _walkLocal(
          currentPath: entry.path,
          root: root,
          configuration: configuration,
          output: output,
        );
      }
    }
  }

  Future<Map<String, _SyncNode>> _enumerateRemote({
    required String sessionId,
    required String root,
    required SyncConfiguration configuration,
  }) async {
    final output = <String, _SyncNode>{};
    await _walkRemote(
      sessionId: sessionId,
      currentPath: root,
      root: root,
      configuration: configuration,
      output: output,
    );
    return output;
  }

  Future<void> _walkRemote({
    required String sessionId,
    required String currentPath,
    required String root,
    required SyncConfiguration configuration,
    required Map<String, _SyncNode> output,
  }) async {
    final listing = await _remoteFileSystem.listDirectory(
      sessionId: sessionId,
      path: currentPath,
      options: FileListOptions(showHidden: configuration.includeHidden),
    );
    for (final entry in listing.entries) {
      if (entry.isSymlink) continue;
      final relativePath = _remotePath.relative(entry.path, from: root);
      for (final name in _remotePath.split(relativePath)) {
        safeDownloadName(name);
      }
      if (!_isIncluded(relativePath, configuration)) {
        continue;
      }
      output[relativePath] = _SyncNode.fromEntry(entry);
      if (entry.isDirectory && configuration.includeSubdirectories) {
        await _walkRemote(
          sessionId: sessionId,
          currentPath: entry.path,
          root: root,
          configuration: configuration,
          output: output,
        );
      }
    }
  }

  bool _isIncluded(String relativePath, SyncConfiguration configuration) {
    if (relativePath.isEmpty || relativePath == '.') {
      return true;
    }
    final include = configuration.includePatterns;
    if (include.isNotEmpty &&
        !include.any((pattern) => _matchesPattern(relativePath, pattern))) {
      return false;
    }
    if (configuration.excludePatterns.any(
      (pattern) => _matchesPattern(relativePath, pattern),
    )) {
      return false;
    }
    return true;
  }

  bool _matchesPattern(String value, String pattern) {
    final escaped = RegExp.escape(pattern)
        .replaceAll(r'\*', '.*')
        .replaceAll(r'\?', '.');
    final regex = RegExp('^$escaped\$');
    return regex.hasMatch(value);
  }

  _EntryClassification _classify({
    required _SyncNode? source,
    required _SyncNode? destination,
  }) {
    if (source == null && destination != null) {
      return const _EntryClassification(
        action: SyncAction.keep,
        reason: 'only_at_destination',
      );
    }
    if (source != null && destination == null) {
      if (source.kind == SyncEntryKind.directory) {
        return const _EntryClassification(
          action: SyncAction.createDirectory,
          reason: 'new_directory',
        );
      }
      if (source.kind == SyncEntryKind.file) {
        return const _EntryClassification(
          action: SyncAction.copyFile,
          reason: 'new_file',
        );
      }
      return const _EntryClassification(
        action: SyncAction.unsupported,
        reason: 'sync_unsupported',
      );
    }

    if (source == null || destination == null) {
      return const _EntryClassification(
        action: SyncAction.conflict,
        reason: 'unclassified',
      );
    }

    if (source.kind != destination.kind) {
      return const _EntryClassification(
        action: SyncAction.conflict,
        reason: 'different_type',
      );
    }

    if (source.kind == SyncEntryKind.directory) {
      return const _EntryClassification(
        action: SyncAction.keep,
        reason: 'existing_directory',
      );
    }

    if (source.kind != SyncEntryKind.file) {
      return const _EntryClassification(
        action: SyncAction.unsupported,
        reason: 'comparison_unsupported',
      );
    }

    final sameSize =
        source.size != null &&
        destination.size != null &&
        source.size == destination.size;
    final sameModified =
        source.modifiedAtMs != null &&
        destination.modifiedAtMs != null &&
        source.modifiedAtMs == destination.modifiedAtMs;
    if (sameSize && sameModified) {
      return const _EntryClassification(
        action: SyncAction.keep,
        reason: 'matching_attributes',
      );
    }
    if (!sameSize) {
      return const _EntryClassification(
        action: SyncAction.updateFile,
        reason: 'different_size',
      );
    }
    return const _EntryClassification(
      action: SyncAction.conflict,
      reason: 'insufficient_evidence',
    );
  }

  Future<_EntryValidation> _revalidateEntry({
    required String sessionId,
    required SyncPlan plan,
    required SyncEntry entry,
  }) async {
    if (entry.action != SyncAction.copyFile &&
        entry.action != SyncAction.updateFile &&
        entry.action != SyncAction.createDirectory) {
      return const _EntryValidation(canProceed: true, reason: '');
    }

    try {
      if (plan.configuration.direction == SyncDirection.localToRemote) {
        final source = await _localFileSystem.stat(entry.sourcePath);
        if (!_matchesEvidence(source, entry.sourceEvidence)) {
          return _EntryValidation(
            canProceed: false,
            reason:
                'El origen cambió después de la vista previa: ${entry.relativePath}',
          );
        }
        if (entry.destinationEvidence != null) {
          final destination = await _remoteFileSystem.stat(
            sessionId: sessionId,
            path: entry.destinationPath,
            followLink: false,
          );
          if (!_matchesEvidence(destination, entry.destinationEvidence)) {
            return _EntryValidation(
              canProceed: false,
              reason:
                  'El destino cambió después de la vista previa: ${entry.relativePath}',
            );
          }
        }
      } else {
        final source = await _remoteFileSystem.stat(
          sessionId: sessionId,
          path: entry.sourcePath,
          followLink: false,
        );
        if (!_matchesEvidence(source, entry.sourceEvidence)) {
          return _EntryValidation(
            canProceed: false,
            reason:
                'El origen cambió después de la vista previa: ${entry.relativePath}',
          );
        }
        if (entry.destinationEvidence != null) {
          final destination = await _localFileSystem.stat(
            entry.destinationPath,
          );
          if (!_matchesEvidence(destination, entry.destinationEvidence)) {
            return _EntryValidation(
              canProceed: false,
              reason:
                  'El destino cambió después de la vista previa: ${entry.relativePath}',
            );
          }
        }
      }
      return const _EntryValidation(canProceed: true, reason: '');
    } on FileSystemException {
      return _EntryValidation(
        canProceed: false,
        reason:
            'No se pudo revalidar el elemento antes de ejecutar: ${entry.relativePath}',
      );
    }
  }

  bool _matchesEvidence(FileEntry entry, SyncEvidence? evidence) {
    if (evidence == null) return true;
    final kind = _toKind(entry.type);
    final modifiedAtMs = entry.modifiedAt?.millisecondsSinceEpoch;
    return kind == evidence.kind &&
        entry.size == evidence.size &&
        modifiedAtMs == evidence.modifiedAtMs;
  }

  Future<void> _createDirectory(
    SyncDirection direction,
    String sessionId,
    SyncEntry entry,
  ) async {
    if (direction == SyncDirection.localToRemote) {
      final parent = _remotePath.dirname(entry.destinationPath);
      await _remoteFileSystem.createDirectory(
        sessionId: sessionId,
        parentPath: parent,
        name: _remotePath.basename(entry.destinationPath),
      );
      return;
    }
    final parent = _localPath.dirname(entry.destinationPath);
    await _localFileSystem.createDirectory(
      parentPath: parent,
      name: _localPath.basename(entry.destinationPath),
    );
  }

  String _remoteJoin(String root, String relative) {
    if (relative.isEmpty || relative == '.') return root;
    return _remotePath.join(root, relative);
  }

  SyncEntryKind _toKind(FileEntryType type) {
    switch (type) {
      case FileEntryType.file:
        return SyncEntryKind.file;
      case FileEntryType.directory:
        return SyncEntryKind.directory;
      case FileEntryType.symlink:
        return SyncEntryKind.symlink;
      case FileEntryType.other:
        return SyncEntryKind.other;
    }
  }
}

class _SyncNode {
  const _SyncNode({
    required this.kind,
    required this.size,
    required this.modifiedAtMs,
  });

  final SyncEntryKind kind;
  final int? size;
  final int? modifiedAtMs;

  SyncEvidence toEvidence() {
    return SyncEvidence(kind: kind, size: size, modifiedAtMs: modifiedAtMs);
  }

  static _SyncNode fromEntry(FileEntry entry) {
    return _SyncNode(
      kind: switch (entry.type) {
        FileEntryType.file => SyncEntryKind.file,
        FileEntryType.directory => SyncEntryKind.directory,
        FileEntryType.symlink => SyncEntryKind.symlink,
        FileEntryType.other => SyncEntryKind.other,
      },
      size: entry.size,
      modifiedAtMs: entry.modifiedAt?.millisecondsSinceEpoch,
    );
  }
}

class _EntryClassification {
  const _EntryClassification({required this.action, required this.reason});

  final SyncAction action;
  final String reason;
}

class _EntryValidation {
  const _EntryValidation({required this.canProceed, required this.reason});

  final bool canProceed;
  final String reason;
}
