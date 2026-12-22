class FileSystemCapabilities {
  const FileSystemCapabilities({
    required this.supportsPermissions,
    required this.supportsSymlinks,
    required this.supportsRename,
    required this.supportsMove,
    required this.supportsDelete,
  });

  final bool supportsPermissions;
  final bool supportsSymlinks;
  final bool supportsRename;
  final bool supportsMove;
  final bool supportsDelete;
}
