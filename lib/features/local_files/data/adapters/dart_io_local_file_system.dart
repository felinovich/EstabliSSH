import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../../core/filesystem/directory_listing.dart';
import '../../../../core/filesystem/file_entry.dart';
import '../../../../core/filesystem/file_list_options.dart';
import '../../../../core/filesystem/file_system_capabilities.dart';
import '../../domain/repositories/local_file_system.dart';

class DartIoLocalFileSystem implements LocalFileSystem {
  const DartIoLocalFileSystem();

  @override
  Future<String> resolveInitialDirectory() async {
    final home = Platform.environment['HOME'];
    if (home != null && home.isNotEmpty) {
      return p.normalize(home);
    }
    final directory = await getApplicationDocumentsDirectory();
    return p.normalize(directory.path);
  }

  @override
  Future<DirectoryListing> listDirectory(
    String path,
    FileListOptions options,
  ) async {
    final directory = Directory(path);
    if (!await directory.exists()) {
      throw FileSystemException('La carpeta no existe', path);
    }
    final entries = <FileEntry>[];
    await for (final entity in directory.list(followLinks: false)) {
      final name = p.basename(entity.path);
      final hidden = name.startsWith('.');
      if (!options.showHidden && hidden) {
        continue;
      }

      final entry = await _toEntry(entity.path, name: name);
      if (_matchesQuery(entry, options.query)) {
        entries.add(entry);
      }
    }
    _sortEntries(entries, options);
    return DirectoryListing(
      path: p.normalize(path),
      entries: entries,
      loadedAt: DateTime.now().toUtc(),
    );
  }

  @override
  Future<FileEntry> stat(String path, {bool followLink = false}) {
    final name = p.basename(path);
    return _toEntry(path, name: name, followLink: followLink);
  }

  @override
  Future<void> createDirectory({
    required String parentPath,
    required String name,
  }) async {
    final normalizedName = name.trim();
    if (normalizedName.isEmpty) {
      throw const FileSystemException(
        'El nombre de carpeta no puede ser vacío',
      );
    }
    final target = p.join(parentPath, normalizedName);
    await Directory(target).create();
  }

  @override
  Future<void> rename({required String path, required String newName}) async {
    final normalized = newName.trim();
    if (normalized.isEmpty) {
      throw const FileSystemException('El nuevo nombre no puede ser vacío');
    }
    final destination = p.join(p.dirname(path), normalized);
    await _moveInternal(
      path: path,
      targetDirectory: p.dirname(destination),
      newName: normalized,
    );
  }

  @override
  Future<void> move({
    required String path,
    required String targetDirectory,
  }) async {
    await _moveInternal(
      path: path,
      targetDirectory: targetDirectory,
      newName: null,
    );
  }

  Future<void> _moveInternal({
    required String path,
    required String targetDirectory,
    required String? newName,
  }) async {
    final source = FileSystemEntity.typeSync(path, followLinks: false);
    if (source == FileSystemEntityType.notFound) {
      throw FileSystemException('No existe el origen', path);
    }
    final destination = p.join(targetDirectory, newName ?? p.basename(path));
    switch (source) {
      case FileSystemEntityType.directory:
        await Directory(path).rename(destination);
        break;
      case FileSystemEntityType.file:
        await File(path).rename(destination);
        break;
      case FileSystemEntityType.link:
        await Link(path).rename(destination);
        break;
      case FileSystemEntityType.unixDomainSock:
      case FileSystemEntityType.pipe:
        throw FileSystemException('Tipo no soportado para mover', path);
      case FileSystemEntityType.notFound:
        throw FileSystemException('No existe el origen', path);
    }
  }

  @override
  Future<void> delete({required String path, required bool recursive}) async {
    final type = await FileSystemEntity.type(path, followLinks: false);
    switch (type) {
      case FileSystemEntityType.directory:
        await Directory(path).delete(recursive: recursive);
        break;
      case FileSystemEntityType.file:
        await File(path).delete();
        break;
      case FileSystemEntityType.link:
        await Link(path).delete();
        break;
      case FileSystemEntityType.unixDomainSock:
      case FileSystemEntityType.pipe:
        throw FileSystemException('Tipo no soportado para eliminar', path);
      case FileSystemEntityType.notFound:
        throw FileSystemException('No existe el elemento', path);
    }
  }

  @override
  Future<void> setPermissions({required String path, required int mode}) async {
    if (Platform.isWindows) {
      throw const FileSystemException(
        'La modificación de permisos POSIX no está disponible en Windows',
      );
    }
    throw FileSystemException(
      'La modificación de permisos locales no está soportada por Dart estándar en esta etapa',
      path,
      OSError('unsupported_operation', mode),
    );
  }

  @override
  FileSystemCapabilities capabilities() {
    return const FileSystemCapabilities(
      supportsPermissions: false,
      supportsSymlinks: true,
      supportsRename: true,
      supportsMove: true,
      supportsDelete: true,
    );
  }

  @override
  String parentOf(String path) {
    final normalized = p.normalize(path);
    final parent = p.dirname(normalized);
    return parent == normalized ? normalized : parent;
  }

  Future<FileEntry> _toEntry(
    String path, {
    required String name,
    bool followLink = false,
  }) async {
    final type = await FileSystemEntity.type(path, followLinks: followLink);
    final stat = await FileStat.stat(path);
    String? linkTarget;
    if (type == FileSystemEntityType.link) {
      try {
        linkTarget = await Link(path).target();
      } catch (_) {
        linkTarget = null;
      }
    }
    return FileEntry(
      name: name,
      path: p.normalize(path),
      type: _toEntryType(type),
      size: stat.type == FileSystemEntityType.file ? stat.size : null,
      modifiedAt: stat.modified.toUtc(),
      isHidden: name.startsWith('.'),
      permissions: FilePermissions(mode: stat.mode & 0xFFF),
      linkTarget: linkTarget,
    );
  }

  FileEntryType _toEntryType(FileSystemEntityType type) {
    switch (type) {
      case FileSystemEntityType.file:
        return FileEntryType.file;
      case FileSystemEntityType.directory:
        return FileEntryType.directory;
      case FileSystemEntityType.link:
        return FileEntryType.symlink;
      case FileSystemEntityType.unixDomainSock:
      case FileSystemEntityType.pipe:
      case FileSystemEntityType.notFound:
        return FileEntryType.other;
    }
    return FileEntryType.other;
  }

  bool _matchesQuery(FileEntry entry, String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) {
      return true;
    }
    return entry.name.toLowerCase().contains(normalized);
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
