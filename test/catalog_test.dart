import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/validate_localizations.dart' as validator;

void main() {
  test('RF-19 valida todos los recursos durante flutter test', () {
    final original = exitCode;
    try {
      exitCode = 0;
      validator.main(['--strict']);
      expect(exitCode, 0);
    } finally {
      exitCode = original;
    }
  });
  test(
    'RF-19 rechaza claves duplicadas, incluso escapadas y UTF-8 dañado',
    () async {
      final root = await Directory.systemTemp.createTemp('arb-');
      addTearDown(() => root.delete(recursive: true));
      final file = File('${root.path}/test.arb');
      await file.writeAsString(r'{"a":"uno","\u0061":"dos"}');
      expect(() => validator.readCatalog(file), throwsFormatException);
      await file.writeAsBytes([0xff]);
      expect(() => validator.readCatalog(file), throwsFormatException);
    },
  );
  test('RF-20 rechaza ramas incompletas, repetidas y parámetros dañados', () {
    for (final text in [
      '{n, plural, other{{n}}}',
      '{n, plural, other{{n}} other{{n}}}',
      '{name',
      '{name!}',
      r'$name',
    ]) {
      expect(() => validator.arguments(text, 'uk'), throwsFormatException);
    }
  });
}
