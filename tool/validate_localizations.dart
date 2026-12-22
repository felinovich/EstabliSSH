import 'dart:convert';
import 'dart:io';

import 'package:establissh/core/localization/languages.dart';

// El decodificador JSON conserva solo el último valor de una clave repetida.
// Examinar nombres (incluidos escapes) antes de construir los mapas.
Map<String, dynamic> readCatalog(File file) {
  final source = utf8.decode(file.readAsBytesSync());
  final stack = <Set<String>>[];
  for (final token in RegExp(
    r'"(?:[^"\\]|\\.)*"\s*:?|[{}]',
  ).allMatches(source)) {
    final part = token[0]!;
    if (part == '{') {
      stack.add({});
    } else if (part == '}') {
      stack.removeLast();
    } else if (part.endsWith(':')) {
      final key = jsonDecode(part.substring(0, part.length - 1)) as String;
      if (!stack.last.add(key)) throw FormatException('Clave duplicada $key');
    }
  }
  return jsonDecode(source) as Map<String, dynamic>;
}

Set<String> messages(Map<String, dynamic> data) =>
    data.keys.where((k) => !k.startsWith('@')).toSet();

// Perfil ICU de EstabliSSH: texto, parámetros simples y un plural cardinal por mensaje.
Set<String> arguments(String text, String locale) {
  final result = <String>{};
  final variable = RegExp(r'\{([a-zA-Z]\w*)\}');
  final plural = RegExp(r'^\{(\w+),\s*plural,\s*').firstMatch(text);
  if (plural != null) {
    final count = plural[1]!;
    result.add(count);
    final branches = <String>{};
    final branch = RegExp(
      r'(=\d+|zero|one|two|few|many|other)\s*\{((?:[^{}]|\{\w+\})+)\}\s*',
    );
    var pos = plural.end;
    while (pos < text.length - 1) {
      final match = branch.matchAsPrefix(text, pos);
      if (match == null || !branches.add(match[1]!)) {
        throw const FormatException('Rama ICU inválida');
      }
      final body = match[2]!;
      if (body.trim().isEmpty ||
          (!match[1]!.startsWith('=') && !body.contains('{$count}'))) {
        throw const FormatException('Falta contador');
      }
      result.addAll(arguments(body, locale));
      pos = match.end;
    }
    final slavic = locale == 'ru' || locale == 'uk';
    if (text.substring(pos) != '}' ||
        !branches.containsAll({
          'other',
          if (slavic) ...['one', 'few', 'many'],
        }) ||
        branches.contains('two') ||
        (!slavic && branches.contains('few'))) {
      throw const FormatException('Plural incompatible');
    }
  } else {
    final rest = text.replaceAllMapped(variable, (m) {
      result.add(m[1]!);
      return '';
    });
    if (rest.contains(RegExp(r'[{}]|\$\w|%[sd]'))) {
      throw const FormatException('Marcador inválido');
    }
  }
  return result;
}

void main(List<String> args) {
  final directory = Directory('lib/l10n');
  File file(String code) => File('${directory.path}/app_$code.arb');
  final catalogs = <String, Map<String, dynamic>>{};
  var failures = 0;
  void report(String issue) {
    stderr.writeln(issue);
    failures++;
  }

  for (final entry in directory.listSync().whereType<File>()) {
    if (entry.path.endsWith('.arb') &&
        !languageNames.keys.any((c) => file(c).uri == entry.uri)) {
      report('Catálogo inesperado ${entry.path}');
    }
  }
  for (final code in languageNames.keys) {
    try {
      final data = readCatalog(file(code));
      if (data['@@locale'] != code) report('$code · código incorrecto');
      catalogs[code] = data;
    } catch (e) {
      report('$code · $e');
    }
  }
  final base = catalogs['es'];
  if (base == null || messages(base).isEmpty) {
    exitCode = 1;
    return;
  }
  final expected = messages(base);
  final source = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where(
        (f) =>
            f.path.endsWith('.dart') &&
            !f.uri.pathSegments.contains('l10n') &&
            !f.path.endsWith('.g.dart'),
      )
      .map((f) => f.readAsStringSync())
      .join('\n');
  final identifiers = RegExp(r'\b\w+\b')
      .allMatches(source)
      .map((m) => m[0])
      .toSet();
  for (final key in expected.where((key) => !identifiers.contains(key))) {
    report('Sin referencia · $key');
  }
  for (final match in RegExp(r'\.l10n\.(\w+)').allMatches(source)) {
    if (!expected.contains(match[1]) && match[1] != 'diagnostic') {
      report('Referencia obsoleta · ${match[1]}');
    }
  }
  final allowed = readCatalog(File('tool/localization_fallbacks.json'));
  for (final entry in allowed.entries) {
    final keys = entry.value;
    if (!languageNames.containsKey(entry.key) ||
        entry.key == 'es' ||
        keys is! List ||
        keys.any((key) => key is! String) ||
        keys.toSet().length != keys.length) {
      report('Inventario de respaldo inválido para ${entry.key}');
      exitCode = 1;
      return;
    }
  }
  for (final code in catalogs.keys) {
    final before = failures;
    final data = catalogs[code]!;
    final actual = messages(data);
    final missing = expected.difference(actual);
    final accepted = Set<String>.from(allowed[code] ?? const []);
    for (final key in {
      ...missing.difference(accepted),
      ...accepted.difference(missing),
      ...actual.difference(expected),
    }) {
      report('$code · falta, sobra o cambió el respaldo de $key');
    }
    for (final key in data.keys.where(
      (k) => k.startsWith('@') && k != '@@locale',
    )) {
      if (!actual.contains(key.substring(1))) {
        report('$code · metadatos huérfanos $key');
      }
    }
    final review = <String>[];
    final fragments = <String>[];
    for (final key in actual.intersection(expected)) {
      try {
        final text = data[key] as String;
        if (text.trim().isEmpty || text.contains('�')) {
          throw const FormatException('Texto vacío o dañado');
        }
        if (RegExp(r'[\x00-\x08\x0b\x0c\x0e-\x1f]').hasMatch(text)) {
          throw const FormatException('Carácter de control inesperado');
        }
        if (RegExp(r'[,–—(\[]\s*$').hasMatch(text) ||
            (text.contains('(') && !text.contains(')'))) {
          fragments.add(key);
        }
        final params = arguments(text, code);
        final types = base['@$key']?['placeholders'] as Map? ?? const {};
        final local = data['@$key']?['placeholders'] as Map? ?? types;
        if (params.length != types.length ||
            !params.containsAll(types.keys.cast<String>()) ||
            local.length != types.length ||
            params.any(
              (p) =>
                  local[p]?['type'] != types[p]?['type'] ||
                  !{
                    'String',
                    'int',
                    'double',
                    'num',
                    'DateTime',
                  }.contains(types[p]?['type']),
            )) {
          throw const FormatException('Parámetros incompatibles');
        }
        final plural = RegExp(r'^\{(\w+),\s*plural,');
        final counter = plural.firstMatch(text)?[1];
        if (counter != plural.firstMatch(base[key] as String)?[1] ||
            (counter != null && types[counter]?['type'] != 'int')) {
          throw const FormatException('Tipo de plural incorrecto');
        }
        if (code != 'es' &&
            (text == base[key] ||
                code != 'en' && text == catalogs['en']?[key]) &&
            !{
              'EstabliSSH',
              'Felmabit',
              'SSH',
              'SFTP',
              'SOCKS5',
              'Terminal',
              'Editor',
              'Alias',
              'Local',
              'Error',
              'OK',
            }.contains(text)) {
          review.add(key);
        }
      } catch (e) {
        report('$code · $key · $e');
      }
    }
    final count = expected.length - missing.length;
    stdout.writeln(
      '$code · $count/${expected.length} · faltan ${missing.length} · coincidencias ${review.length} · errores ${failures - before} · cobertura ${(100 * count / expected.length).toStringAsFixed(2)} % · posibles cortes ${fragments.length} · revisión humana pendiente',
    );
    if (args.contains('--details')) {
      if (missing.isNotEmpty) {
        stdout.writeln('Faltantes · ${missing.join(', ')}');
      }
      if (review.isNotEmpty) {
        stdout.writeln('Coincidencias · ${review.join(', ')}');
      }
      if (fragments.isNotEmpty) {
        stdout.writeln('Posibles cortes · ${fragments.join(', ')}');
      }
    }
    if (args.contains('--strict') && missing.isNotEmpty) {
      report('$code · traducción parcial');
    }
  }
  if (failures != 0) exitCode = 1;
}
