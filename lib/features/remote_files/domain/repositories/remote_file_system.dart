import '../../../../core/filesystem/directory_listing.dart';
import '../../../../core/filesystem/file_entry.dart';
import '../../../../core/filesystem/file_list_options.dart';
import '../../../../core/filesystem/file_system_capabilities.dart';

abstract interface class RemoteFileSystem {
  Future<String> resolveInitialDirectory({
    required String sessionId,
    String? preferredPath,
  });
  Future<DirectoryListing> listDirectory({
    required String sessionId,
    required String path,
    required FileListOptions options,
  });
  Future<FileEntry> stat({
    required String sessionId,
    required String path,
    bool followLink = false,
  });
  Future<void> createDirectory({
    required String sessionId,
    required String parentPath,
    required String name,
  });
  Future<void> rename({
    required String sessionId,
    required String path,
    required String newName,
  });
  Future<void> move({
    required String sessionId,
    required String path,
    required String targetDirectory,
  });
  Future<void> delete({
    required String sessionId,
    required String path,
    required FileEntryType type,
  });
  Future<void> setPermissions({
    required String sessionId,
    required String path,
    required int mode,
  });
  Future<String> readLink({required String sessionId, required String path});
  Future<void> createLink({
    required String sessionId,
    required String linkPath,
    required String targetPath,
  });
  FileSystemCapabilities capabilities();
  String parentOf(String path);
}
