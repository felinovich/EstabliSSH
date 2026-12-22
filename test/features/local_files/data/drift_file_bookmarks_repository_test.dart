import 'package:drift/native.dart';
import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:establissh/core/database/app_database.dart';
import 'package:establissh/core/filesystem/file_bookmark.dart';
import 'package:establissh/features/local_files/data/repositories/drift_file_bookmarks_repository.dart';

void main() {
  late AppDatabase database;
  late DriftFileBookmarksRepository repository;

  setUp(() {
    database = AppDatabase(executor: NativeDatabase.memory());
    repository = DriftFileBookmarksRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('guarda y observa marcadores locales y remotos', () async {
    await database
        .into(database.profiles)
        .insert(
          ProfilesCompanion.insert(
            id: 'profile-1',
            alias: 'Servidor',
            host: 'example.com',
            port: const Value(22),
            username: 'test',
            authKind: 'password',
            updatedAt: DateTime.now().toUtc().millisecondsSinceEpoch,
          ),
        );
    await repository.save(
      const FileBookmark(
        id: 'b-1',
        profileId: null,
        side: FileBookmarkSide.local,
        label: 'Inicio',
        location: '/Users/test',
      ),
    );
    await repository.save(
      const FileBookmark(
        id: 'b-2',
        profileId: 'profile-1',
        side: FileBookmarkSide.remote,
        label: 'Logs',
        location: '/var/log',
      ),
    );

    final items = await repository.watchAll().first;
    expect(items.length, 2);
    expect(
      items.where((b) => b.side == FileBookmarkSide.remote).single.location,
      '/var/log',
    );
  });

  test('elimina marcador existente', () async {
    await repository.save(
      const FileBookmark(
        id: 'b-1',
        profileId: null,
        side: FileBookmarkSide.local,
        label: 'Inicio',
        location: '/Users/test',
      ),
    );
    await repository.delete('b-1');
    final items = await repository.watchAll().first;
    expect(items, isEmpty);
  });
}
