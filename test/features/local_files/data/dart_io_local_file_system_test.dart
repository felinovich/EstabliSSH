import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:establissh/core/filesystem/file_list_options.dart';
import 'package:establissh/features/local_files/data/adapters/dart_io_local_file_system.dart';

void main() {
  const fileSystem = DartIoLocalFileSystem();
  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp(
      'establissh-local-files-test-',
    );
    await Directory('${root.path}/docs').create();
    await File('${root.path}/docs/readme.txt').writeAsString('hello');
    await File('${root.path}/.hidden.txt').writeAsString('hidden');
  });

  tearDown(() async {
    if (await root.exists()) {
      await root.delete(recursive: true);
    }
  });

  test('lista directorio ocultando archivos ocultos por defecto', () async {
    final listing = await fileSystem.listDirectory(
      root.path,
      const FileListOptions(),
    );
    final names = listing.entries.map((e) => e.name).toList(growable: false);
    expect(names.contains('.hidden.txt'), isFalse);
    expect(names.contains('docs'), isTrue);
  });

  test('permite mostrar ocultos y filtrar por nombre', () async {
    final listing = await fileSystem.listDirectory(
      root.path,
      const FileListOptions(showHidden: true, query: '.hidden'),
    );
    expect(listing.entries.length, 1);
    expect(listing.entries.first.name, '.hidden.txt');
  });

  test('crea, renombra, mueve y elimina carpeta local', () async {
    await fileSystem.createDirectory(parentPath: root.path, name: 'tmp');
    await fileSystem.rename(path: '${root.path}/tmp', newName: 'tmp2');

    await fileSystem.move(
      path: '${root.path}/tmp2',
      targetDirectory: '${root.path}/docs',
    );
    expect(await Directory('${root.path}/docs/tmp2').exists(), isTrue);

    await fileSystem.delete(path: '${root.path}/docs/tmp2', recursive: true);
    expect(await Directory('${root.path}/docs/tmp2').exists(), isFalse);
  });
}
