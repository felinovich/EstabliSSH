// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:establissh/core/database/app_database.dart';
import 'package:establissh/core/ui/branding/establissh_branding.dart';
import 'package:establissh/features/transfers/application/services/transfer_queue_manager.dart';
import 'package:establissh/features/terminal/presentation/pages/terminal_page.dart';

void main() {
  test('RF-10 nombres remotos deben ser componentes locales', () {
    for (final name in ['', '.', '..', '/tmp', 'a/b', r'..\x', 'a\x00']) {
      expect(() => safeDownloadName(name), throwsFormatException);
    }
    expect(safeDownloadName('año.txt'), 'año.txt');
  });
  test('RF-11 no ejecuta el pegado rechazado ni agrega Enter', () async {
    final sent = <String>[];
    final terminal = GuardedTerminal((_) async => false);
    terminal.onOutput = sent.add;
    terminal.paste('a\nb');
    await Future<void>.delayed(Duration.zero);
    expect(sent, isEmpty);
    terminal.paste('ls');
    expect(sent, ['ls']);
    terminal.write('\x1b[31mñ\x1b[0m');
    expect(terminal.buffer.getText(), contains('ñ'));
  });
  test('RF-22 identidad comunitaria', () {
    expect(ProductIdentity.name, 'EstabliSSH');
    expect(ProductIdentity.sponsor, 'Felmabit');
    expect(Uri.parse(ProductIdentity.website).scheme, 'https');
  });
  for (final from in [1, 2, 3]) {
    test(
      'RF-02/18 migración sintética v$from a v4 sin perder preferencias',
      () async {
        final dir = await Directory.systemTemp.createTemp('establi-db-');
        addTearDown(() => dir.delete(recursive: true));
        final file = File('${dir.path}/db');
        final db = AppDatabase(executor: NativeDatabase(file));
        try {
          await db.customStatement(
            "UPDATE settings SET value='uk' WHERE key='locale'",
          );
          await db.customStatement('DROP TABLE tunnel_configurations');
          if (from < 3) {
            await db.customStatement('DROP TABLE transfer_events');
            await db.customStatement('DROP TABLE transfers');
          }
          if (from < 2) {
            await db.customStatement('DROP TABLE bookmarks');
          }
          await db.customStatement('PRAGMA user_version=$from');
        } finally {
          await db.close();
        }
        final migrated = AppDatabase(executor: NativeDatabase(file));
        addTearDown(migrated.close);
        expect(
          (await migrated
                  .customSelect("SELECT value FROM settings WHERE key='locale'")
                  .getSingle())
              .data['value'],
          'uk',
        );
        expect(
          (await migrated.customSelect('PRAGMA user_version').getSingle())
              .data
              .values
              .single,
          4,
        );
        expect(
          await migrated.customSelect('PRAGMA foreign_key_check').get(),
          isEmpty,
        );
        for (final name in [
          'bookmarks',
          'transfers',
          'transfer_events',
          'tunnel_configurations',
        ]) {
          expect(
            await migrated.customSelect('SELECT * FROM $name').get(),
            isEmpty,
          );
        }
      },
    );
  }
}
