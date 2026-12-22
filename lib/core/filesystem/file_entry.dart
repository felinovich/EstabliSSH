enum FileEntryType { file, directory, symlink, other }

class FilePermissions {
  const FilePermissions({required this.mode});

  final int mode;

  String get octal => mode.toRadixString(8).padLeft(4, '0');
}

class FileEntry {
  const FileEntry({
    required this.name,
    required this.path,
    required this.type,
    required this.size,
    required this.modifiedAt,
    required this.isHidden,
    required this.permissions,
    this.linkTarget,
  });

  final String name;
  final String path;
  final FileEntryType type;
  final int? size;
  final DateTime? modifiedAt;
  final bool isHidden;
  final FilePermissions? permissions;
  final String? linkTarget;

  bool get isDirectory => type == FileEntryType.directory;
  bool get isSymlink => type == FileEntryType.symlink;
}
