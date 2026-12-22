import 'package:cupertino_ui/cupertino_ui.dart' as cupertino;
import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:material_ui/material_ui.dart' as material;

import '../../l10n/app_localizations.dart';
import 'languages.dart';

Locale resolveLanguage(String preference, List<Locale>? locales) {
  final manual = languageNames.containsKey(preference);
  for (final locale in locales ?? const <Locale>[]) {
    if (manual
        ? locale.languageCode == preference
        : languageNames.containsKey(locale.languageCode)) {
      return locale;
    }
  }
  return Locale(manual ? preference : 'es');
}

class SpanishFallback<T> extends LocalizationsDelegate<T> {
  const SpanishFallback(this.source);
  final LocalizationsDelegate<T> source;
  @override
  Type get type => source.type;

  @override
  bool isSupported(Locale locale) =>
      languageNames.containsKey(locale.languageCode);

  @override
  Future<T> load(Locale locale) =>
      source.load(source.isSupported(locale) ? locale : const Locale('es'));

  @override
  bool shouldReload(SpanishFallback<T> old) => source != old.source;
}

const delegates = <LocalizationsDelegate<dynamic>>[
  AppLocalizations.delegate,
  SpanishFallback(material.GlobalMaterialLocalizations.delegate),
  SpanishFallback(GlobalWidgetsLocalizations.delegate),
  SpanishFallback(cupertino.GlobalCupertinoLocalizations.delegate),
  SpanishFallback(fluent.FluentLocalizations.delegate),
];
