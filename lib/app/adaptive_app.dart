import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/localization/locale.dart';
import '../l10n/app_localizations.dart';

import 'package:cupertino_ui/cupertino_ui.dart' as cupertino;
import 'package:material_ui/material_ui.dart' as material;
import 'package:yaru/yaru.dart';

import '../core/platform/app_platform.dart';
import '../core/theme/app_theme_mode.dart';
import 'providers.dart';
import '../core/ui/adaptive/workspace.dart';
import 'routing/app_router.dart';

class AdaptiveApp extends ConsumerWidget {
  const AdaptiveApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final platform = ref.watch(appPlatformProvider);
    final themeMode = ref.watch(themeModeProvider);
    final localeCode = ref.watch(localeCodeProvider);
    final router = ref.watch(appRouterProvider);
    Locale resolve(List<Locale>? locales, Iterable<Locale> supported) =>
        resolveLanguage(localeCode, locales);
    final locale = localeCode == 'system'
        ? null
        : resolveLanguage(
            localeCode,
            WidgetsBinding.instance.platformDispatcher.locales,
          );

    Widget bridge(BuildContext context, Widget? child) {
      final dark = switch (themeMode) {
        AppThemeMode.system =>
          MediaQuery.platformBrightnessOf(context) == Brightness.dark,
        AppThemeMode.light => false,
        AppThemeMode.dark => true,
      };
      return material.Theme(
        data: workspaceTheme(
          material.ThemeData(
            brightness: dark ? Brightness.dark : Brightness.light,
          ),
        ),
        child: child!,
      );
    }

    switch (platform) {
      case AppPlatform.windows:
        return fluent.FluentApp.router(
          builder: bridge,
          debugShowCheckedModeBanner: false,
          routerConfig: router,
          title: 'EstabliSSH',
          themeMode: _fluentThemeMode(themeMode),
          theme: fluent.FluentThemeData(
            brightness: fluent.Brightness.light,
            accentColor: fluent.Colors.blue,
          ),
          darkTheme: fluent.FluentThemeData(
            brightness: fluent.Brightness.dark,
            accentColor: fluent.Colors.blue,
          ),
          locale: locale,
          localizationsDelegates: delegates,
          supportedLocales: AppLocalizations.supportedLocales,
          localeListResolutionCallback: resolve,
        );
      case AppPlatform.linux:
        return YaruTheme(
          data: const YaruThemeData(),
          child: material.MaterialApp.router(
            debugShowCheckedModeBanner: false,
            routerConfig: router,
            title: 'EstabliSSH',
            theme: workspaceTheme(yaruLight),
            darkTheme: workspaceTheme(yaruDark),
            themeMode: _materialThemeMode(themeMode),
            locale: locale,
            localizationsDelegates: delegates,
            supportedLocales: AppLocalizations.supportedLocales,
            localeListResolutionCallback: resolve,
          ),
        );
      case AppPlatform.macos:
      case AppPlatform.ios:
        return cupertino.CupertinoApp.router(
          builder: bridge,
          debugShowCheckedModeBanner: false,
          routerConfig: router,
          title: 'EstabliSSH',
          theme: _cupertinoTheme(themeMode),
          locale: locale,
          localizationsDelegates: delegates,
          supportedLocales: AppLocalizations.supportedLocales,
          localeListResolutionCallback: resolve,
        );
      case AppPlatform.android:
        return material.MaterialApp.router(
          debugShowCheckedModeBanner: false,
          routerConfig: router,
          title: 'EstabliSSH',
          theme: workspaceTheme(material.ThemeData.light()),
          darkTheme: workspaceTheme(material.ThemeData.dark()),
          themeMode: _materialThemeMode(themeMode),
          locale: locale,
          localizationsDelegates: delegates,
          supportedLocales: AppLocalizations.supportedLocales,
          localeListResolutionCallback: resolve,
        );
    }
  }

  fluent.ThemeMode _fluentThemeMode(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.light:
        return fluent.ThemeMode.light;
      case AppThemeMode.dark:
        return fluent.ThemeMode.dark;
      case AppThemeMode.system:
        return fluent.ThemeMode.system;
    }
  }

  material.ThemeMode _materialThemeMode(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.light:
        return material.ThemeMode.light;
      case AppThemeMode.dark:
        return material.ThemeMode.dark;
      case AppThemeMode.system:
        return material.ThemeMode.system;
    }
  }

  cupertino.CupertinoThemeData _cupertinoTheme(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.light:
        return const cupertino.CupertinoThemeData(
          brightness: cupertino.Brightness.light,
          primaryColor: cupertino.Color(0xff0b6458),
        );
      case AppThemeMode.dark:
        return const cupertino.CupertinoThemeData(
          brightness: cupertino.Brightness.dark,
          primaryColor: cupertino.Color(0xff79eed8),
        );
      case AppThemeMode.system:
        return const cupertino.CupertinoThemeData(
          primaryColor: cupertino.Color(0xff0b6458),
        );
    }
  }
}
