import '../../../../core/filesystem/file_bookmark.dart';

abstract interface class FileBookmarksRepository {
  Stream<List<FileBookmark>> watchAll();
  Future<void> save(FileBookmark bookmark);
  Future<void> delete(String id);
}
