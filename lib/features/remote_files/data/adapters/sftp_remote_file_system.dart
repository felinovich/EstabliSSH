import 'package:path/path.dart' as p;

import '../../../../core/filesystem/directory_listing.dart';
import '../../../../core/filesystem/file_entry.dart';
import '../../../../core/filesystem/file_list_options.dart';
import '../../../../core/filesystem/file_system_capabilities.dart';
import '../../../sessions/domain/repositories/ssh_session_manager.dart';
import '../../../sessions/domain/services/ssh_connection_factory.dart';
import '../../domain/repositories/remote_file_system.dart';

class SftpRemoteFileSystem implements RemoteFileSystem {
  SftpRemoteFileSystem(this._sessionManager);

  final SshSessionManager _sessionManager;
  final _posix = p.posix;

  @override
  Future<String> resolveInitialDirectory({
    required String sessionId,
    String? preferredPath,
  }) async {
    return _sessionManager.withSftpClient(sessionId, (client) async {
      if (preferredPath != null && preferredPath.trim().isNotEmpty) {
        return client.absolute(preferredPath.trim());
      }
      return client.absolute('.');
    });
  }

  @override
  Future<DirectoryListing> listDirectory({
    required String sessionId,
    required String path,
    required FileListOptions options,
  }) async {
    return _sessionManager.withSftpClient(sessionId, (client) async {
      final items = await client.listDirectory(path);
      final entries = <FileEntry>[];
      for (final item in items) {
        if (item.filename == '.' || item.filename == '..') {
          continue;
        }
        if (item.filename.isEmpty ||
            item.filename.contains('/') ||
            item.filename.contains('\x00')) {
          throw const FormatException('invalid_filename');
        }
        final hidden = item.filename.startsWith('.');
        if (!options.showHidden && hidden) {
          continue;
        }
        final fullPath = _posix.normalize(_posix.join(path, item.filename));
        if (options.query.trim().isNotEmpty &&
            !item.filename.toLowerCase().contains(
              options.query.trim().toLowerCase(),
            )) {
          continue;
        }

        String? linkTarget;
        if (item.attributes.type == SshSftpEntryType.symlink) {
          try {
            linkTarget = await client.readLink(fullPath);
          } catch (_) {
            linkTarget = null;
          }
        }
        entries.add(
          FileEntry(
            name: item.filename,
            path: fullPath,
            type: _toEntryType(item.attributes.type),
            size: item.attributes.size,
            modifiedAt: item.attributes.modifyTime,
            isHidden: hidden,
            permissions: item.attributes.permissions == null
                ? null
                : FilePermissions(mode: item.attributes.permissions!.mode),
            linkTarget: linkTarget,
          ),
        );
      }
      _sortEntries(entries, options);
      return DirectoryListing(
        path: _posix.normalize(path),
        entries: entries,
        loadedAt: DateTime.now().toUtc(),
      );
    });
  }

  @override
  Future<FileEntry> stat({
    required String sessionId,
    required String path,
    bool followLink = false,
  }) async {
    return _sessionManager.withSftpClient(sessionId, (client) async {
      final attrs = await client.stat(path, followLink: followLink);
      String? linkTarget;
      if (attrs.type == SshSftpEntryType.symlink) {
        try {
          linkTarget = await client.readLink(path);
        } catch (_) {
          linkTarget = null;
        }
      }
      return FileEntry(
        name: _posix.basename(path),
        path: _posix.normalize(path),
        type: _toEntryType(attrs.type),
        size: attrs.size,
        modifiedAt: attrs.modifyTime,
        isHidden: _posix.basename(path).startsWith('.'),
        permissions: attrs.permissions == null
            ? null
            : FilePermissions(mode: attrs.permissions!.mode),
        linkTarget: linkTarget,
      );
    });
  }

  @override
  Future<void> createDirectory({
    required String sessionId,
    required String parentPath,
    required String name,
  }) async {
    final normalizedName = name.trim();
    if (normalizedName.isEmpty) {
      throw const FormatException('El nombre de carpeta no puede ser vacío');
    }
    return _sessionManager.withSftpClient(sessionId, (client) async {
      final target = _posix.join(parentPath, normalizedName);
      await client.createDirectory(target);
    });
  }

  @override
  Future<void> rename({
    required String sessionId,
    required String path,
    required String newName,
  }) async {
    final normalized = newName.trim();
    if (normalized.isEmpty) {
      throw const FormatException('El nuevo nombre no puede ser vacío');
    }
    final target = _posix.join(_posix.dirname(path), normalized);
    return _sessionManager.withSftpClient(sessionId, (client) async {
      await client.rename(path, target);
    });
  }

  @override
  Future<void> move({
    required String sessionId,
    required String path,
    required String targetDirectory,
  }) async {
    return _sessionManager.withSftpClient(sessionId, (client) async {
      final target = _posix.join(targetDirectory, _posix.basename(path));
      await client.rename(path, target);
    });
  }

  @override
  Future<void> delete({
    required String sessionId,
    required String path,
    required FileEntryType type,
  }) async {
    return _sessionManager.withSftpClient(sessionId, (client) async {
      if (type == FileEntryType.directory) {
        await client.removeDirectory(path);
      } else {
        await client.removeFile(path);
      }
    });
  }

  @override
  Future<void> setPermissions({
    required String sessionId,
    required String path,
    required int mode,
  }) async {
    return _sessionManager.withSftpClient(sessionId, (client) async {
      await client.setPermissions(path, mode);
    });
  }

  @override
  Future<String> readLink({required String sessionId, required String path}) {
    return _sessionManager.withSftpClient(sessionId, (client) {
      return client.readLink(path);
    });
  }

  @override
  Future<void> createLink({
    required String sessionId,
    required String linkPath,
    required String targetPath,
  }) {
    return _sessionManager.withSftpClient(sessionId, (client) {
      return client.createLink(linkPath: linkPath, targetPath: targetPath);
    });
  }

  @override
  FileSystemCapabilities capabilities() {
    return const FileSystemCapabilities(
      supportsPermissions: true,
      supportsSymlinks: true,
      supportsRename: true,
      supportsMove: true,
      supportsDelete: true,
    );
  }

  @override
  String parentOf(String path) {
    final normalized = _posix.normalize(path);
    final parent = _posix.dirname(normalized);
    return parent == normalized ? normalized : parent;
  }

  FileEntryType _toEntryType(SshSftpEntryType type) {
    switch (type) {
      case SshSftpEntryType.file:
        return FileEntryType.file;
      case SshSftpEntryType.directory:
        return FileEntryType.directory;
      case SshSftpEntryType.symlink:
        return FileEntryType.symlink;
      case SshSftpEntryType.other:
        return FileEntryType.other;
    }
  }

  void _sortEntries(List<FileEntry> entries, FileListOptions options) {
    int compare(FileEntry a, FileEntry b) {
      final folderOrder = a.isDirectory == b.isDirectory
          ? 0
          : (a.isDirectory ? -1 : 1);
      if (folderOrder != 0) {
        return folderOrder;
      }
      final value = switch (options.sortField) {
        FileSortField.name => a.name.toLowerCase().compareTo(
          b.name.toLowerCase(),
        ),
        FileSortField.size => (a.size ?? -1).compareTo(b.size ?? -1),
        FileSortField.modifiedAt =>
          (a.modifiedAt?.millisecondsSinceEpoch ?? 0).compareTo(
            b.modifiedAt?.millisecondsSinceEpoch ?? 0,
          ),
        FileSortField.type => a.type.name.compareTo(b.type.name),
      };
      return options.ascending ? value : -value;
    }

    entries.sort(compare);
  }
}
