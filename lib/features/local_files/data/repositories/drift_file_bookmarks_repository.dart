import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/filesystem/file_bookmark.dart';
import '../../domain/repositories/file_bookmarks_repository.dart';

class DriftFileBookmarksRepository implements FileBookmarksRepository {
  DriftFileBookmarksRepository(this._database);

  final AppDatabase _database;

  @override
  Stream<List<FileBookmark>> watchAll() {
    final query = _database.select(_database.bookmarks)
      ..orderBy([(row) => OrderingTerm.asc(row.label)]);
    return query.watch().map(
      (rows) => rows.map(_toDomain).toList(growable: false),
    );
  }

  @override
  Future<void> save(FileBookmark bookmark) async {
    await _database
        .into(_database.bookmarks)
        .insertOnConflictUpdate(
          BookmarksCompanion(
            id: Value(bookmark.id),
            profileId: Value(bookmark.profileId),
            side: Value(_toSideDb(bookmark.side)),
            label: Value(bookmark.label.trim()),
            location: Value(bookmark.location.trim()),
          ),
        );
  }

  @override
  Future<void> delete(String id) async {
    await (_database.delete(
      _database.bookmarks,
    )..where((tbl) => tbl.id.equals(id))).go();
  }

  FileBookmark _toDomain(Bookmark row) {
    return FileBookmark(
      id: row.id,
      profileId: row.profileId,
      side: row.side == 'remote'
          ? FileBookmarkSide.remote
          : FileBookmarkSide.local,
      label: row.label,
      location: row.location,
    );
  }

  String _toSideDb(FileBookmarkSide side) {
    switch (side) {
      case FileBookmarkSide.local:
        return 'local';
      case FileBookmarkSide.remote:
        return 'remote';
    }
  }
}
