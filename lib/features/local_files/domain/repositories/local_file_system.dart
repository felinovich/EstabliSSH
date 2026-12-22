import '../../../../core/filesystem/directory_listing.dart';
import '../../../../core/filesystem/file_entry.dart';
import '../../../../core/filesystem/file_list_options.dart';
import '../../../../core/filesystem/file_system_capabilities.dart';

abstract interface class LocalFileSystem {
  Future<String> resolveInitialDirectory();
  Future<DirectoryListing> listDirectory(String path, FileListOptions options);
  Future<FileEntry> stat(String path, {bool followLink = false});
  Future<void> createDirectory({
    required String parentPath,
    required String name,
  });
  Future<void> rename({required String path, required String newName});
  Future<void> move({required String path, required String targetDirectory});
  Future<void> delete({required String path, required bool recursive});
  Future<void> setPermissions({required String path, required int mode});
  FileSystemCapabilities capabilities();
  String parentOf(String path);
}
