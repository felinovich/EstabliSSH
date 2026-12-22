import 'package:establissh/features/connections/domain/entities/connection_profile.dart';
import 'package:establissh/features/connections/domain/repositories/connection_profiles_repository.dart';
import 'package:establissh/features/remote_files/domain/repositories/remote_file_system.dart';
import 'package:establissh/features/transfers/domain/entities/transfer_task.dart';
import 'package:xterm3/xterm.dart' show TerminalView;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:establissh/app/bootstrap.dart';
import 'package:establissh/app/providers.dart';
import 'package:establissh/app/routing/app_router.dart';
import 'package:establissh/core/database/app_database.dart';
import 'package:establissh/core/filesystem/directory_listing.dart';
import 'package:establissh/core/filesystem/file_list_options.dart';
import 'package:establissh/core/filesystem/file_entry.dart';
import 'package:material_ui/material_ui.dart' as material;
import 'package:establissh/features/sessions/domain/entities/ssh_session.dart';
import 'package:establissh/features/sessions/domain/repositories/ssh_session_manager.dart';
import 'package:establissh/features/sessions/domain/services/ssh_connection_factory.dart';
import 'package:establissh/core/filesystem/file_system_capabilities.dart';
import 'package:establissh/core/localization/diagnostics.dart';
import 'package:establissh/core/localization/formatters.dart';
import 'package:establissh/core/localization/languages.dart';
import 'package:establissh/core/localization/locale.dart';
import 'package:establissh/core/platform/app_platform.dart';
import 'package:establissh/core/security/credential_store.dart';
import 'package:establissh/core/theme/app_theme_mode.dart';
import 'package:establissh/core/ui/adaptive/language_selector.dart';
import 'package:establissh/features/local_files/domain/repositories/local_file_system.dart';
import 'package:establissh/features/settings/data/repositories/drift_preferences_repository.dart';
import 'package:establissh/features/settings/domain/entities/app_preferences.dart';
import 'package:establissh/features/settings/domain/repositories/preferences_repository.dart';
import 'package:establissh/l10n/app_localizations.dart';

class _Shell extends Mock implements SshShellSession {}

class _Manager extends Mock implements SshSessionManager {}

class _Files extends Mock implements LocalFileSystem {}

class _Settings extends Mock implements PreferencesRepository {}

ProviderContainer fixture(
  AppPlatform platform,
  AppPreferences initial, {
  SshSessionManager? manager,
  List<SshSession> sessions = const [],
  List<FileEntry> entries = const [],
  List<ConnectionProfile> profiles = const [],
  List<TransferTask> transfers = const [],
  RemoteFileSystem? remote,
  ConnectionProfilesRepository? repository,
}) {
  final files = _Files();
  when(files.resolveInitialDirectory).thenAnswer((_) async => '/');
  when(files.capabilities).thenReturn(
    const FileSystemCapabilities(
      supportsPermissions: false,
      supportsSymlinks: false,
      supportsRename: false,
      supportsMove: false,
      supportsDelete: false,
    ),
  );
  when(() => files.listDirectory('/', any())).thenAnswer(
    (_) async => DirectoryListing(
      path: '/',
      entries: entries,
      loadedAt: DateTime.utc(2026),
    ),
  );
  final db = AppDatabase(executor: NativeDatabase.memory());
  final preferences = _Settings();
  final updates = StreamController<AppPreferences>();
  updates.add(initial);
  when(preferences.watch).thenAnswer((_) => updates.stream);
  when(() => preferences.save(any())).thenAnswer(
    (call) async =>
        updates.add(call.positionalArguments.first as AppPreferences),
  );
  final container = ProviderContainer(
    overrides: [
      appPlatformProvider.overrideWithValue(platform),
      appDatabaseProvider.overrideWithValue(db),
      preferencesRepositoryProvider.overrideWithValue(preferences),
      localFileSystemProvider.overrideWithValue(files),
      profilesProvider.overrideWith((_) => Stream.value(profiles)),
      if (remote != null) remoteFileSystemProvider.overrideWithValue(remote),
      if (repository != null)
        connectionProfilesRepositoryProvider.overrideWithValue(repository),
      if (manager != null) sshSessionManagerProvider.overrideWithValue(manager),
      sshSessionsProvider.overrideWith((_) => Stream.value(sessions)),
      sshIdentitiesProvider.overrideWith((_) => Stream.value(const [])),
      knownHostsProvider.overrideWith((_) => Stream.value(const [])),
      fileBookmarksProvider.overrideWith((_) => Stream.value(const [])),
      transferTasksProvider.overrideWith((_) => Stream.value(transfers)),
      tunnelConfigurationsProvider.overrideWith((_) => Stream.value(const [])),
      tunnelSessionsProvider.overrideWith((_) => Stream.value(const [])),
      credentialStoreAvailabilityProvider.overrideWith(
        (_) async => CredentialStoreAvailability.available,
      ),
    ],
  );
  addTearDown(() async {
    container.dispose();
    await updates.close();
    await db.close();
  });
  return container;
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    registerFallbackValue(AppPreferences.defaults);
    registerFallbackValue(const FileListOptions());
  });
  test('RF-17 respeta prioridad, región y respaldo', () {
    for (final pair
        in 'es_DO es_ES es_MX en_US en_GB fr_FR fr_CA pt_BR pt_PT de_DE de_AT nl_NL nl_BE qu_PE qu_BO ay_BO gn_PY yua_MX ht_HT uk_UA'
            .split(' ')) {
      final parts = pair.split('_');
      final locales = [
        const Locale('ja'),
        Locale(parts.first, parts.last),
        const Locale('it'),
      ];
      expect(resolveLanguage('system', locales).toString(), pair);
      expect(resolveLanguage('ru', locales).languageCode, 'ru');
    }
    expect(resolveLanguage('system', [const Locale('ja')]), const Locale('es'));
    expect(resolveLanguage('!!', null), const Locale('es'));
    expect(
      AppLocalizations.supportedLocales.map((e) => e.languageCode),
      unorderedEquals(languageNames.keys),
    );
  });
  test(
    'RF-18 conserva preferencias válidas y recupera ausentes o inválidas',
    () async {
      final db = AppDatabase(executor: NativeDatabase.memory());
      addTearDown(db.close);
      final repo = DriftPreferencesRepository(db);
      for (final code in [...languageNames.keys, 'system']) {
        await repo.save(AppPreferences.defaults.copyWith(localeCode: code));
        expect((await DriftPreferencesRepository(db).read()).localeCode, code);
      }
      for (final code in ['', 'unknown', 'en-US']) {
        await expectLater(
          repo.save(AppPreferences.defaults.copyWith(localeCode: code)),
          throwsArgumentError,
        );
        await db.customStatement(
          "UPDATE settings SET value=? WHERE key='locale'",
          [code],
        );
        expect((await repo.read()).localeCode, 'system');
      }
      await db.delete(db.settings).go();
      expect((await repo.read()).localeCode, 'system');
    },
  );
  for (final code in languageNames.keys) {
    test('RF-19/20 $code · Unicode, ICU, delegados y formatos', () async {
      final locale = Locale(code);
      final l = lookupAppLocalizations(locale);
      const sample =
          "e\u0301 · Avañe'ẽ · Ελληνικά · Українська · Maaya t'aan · Kreyòl";
      expect(l.deleteNamed(sample), contains(sample));
      expect(l.diagnostic('start_failed'), l.errorTunnel);
      expect(l.diagnostic(sample), isNot(contains(sample)));
      for (final count in [0, 1, 2, 3, 4, 5, 11, 21, 22, 25, 100, 101]) {
        for (final msg in [
          l.selectedItems(count),
          l.confirmDeletion(count),
          l.pendingTransfers(count),
          l.activeSessions(count),
          l.deletedItems(count),
        ]) {
          expect(msg, isNot(contains('{')));
          if (count != 0) expect(msg, contains('$count'));
        }
      }
      if (['ru', 'uk'].contains(code)) {
        expect(
          l.selectedItems(21),
          endsWith(code == 'ru' ? 'элемент' : 'елемент'),
        );
        expect(
          l.selectedItems(22),
          endsWith(code == 'ru' ? 'элемента' : 'елементи'),
        );
        expect(
          l.selectedItems(11),
          endsWith(code == 'ru' ? 'элементов' : 'елементів'),
        );
      }
      final formats = LocaleFormats(locale);
      expect(formats.timestamp(DateTime.utc(2026)), isNotEmpty);
      expect(formats.bytes(1 << 34), endsWith(' B'));
      expect(formats.size(1024, binary: true), endsWith('KiB'));
      expect(formats.speed(1000), endsWith('kB/s'));
      expect(formats.remaining(20, 0), isNull);
      expect(formats.remaining(65, 1), contains('1 min'));
      expect(formats.percent(0.5), contains('50'));
      for (final delegate in delegates) {
        expect(await delegate.load(locale), isNotNull);
      }
      final fallback = {'ht', 'qu', 'ay', 'yua', 'gn'}.contains(code);
      expect(formats.numbers, fallback ? 'es' : code);
      expect(formats.dates, fallback ? 'es' : code);
      expect(
        delegates.whereType<SpanishFallback>().map(
          (delegate) => delegate.source.isSupported(locale),
        ),
        [!fallback, !fallback, !fallback, !fallback && code != 'gl'],
        reason: 'Material, Widgets, Cupertino y Fluent para $code',
      );
      debugPrint(
        'RF-21 $code ${formats.numbers}/${formats.dates} ${delegates.whereType<SpanishFallback>().map((d) => d.source.isSupported(locale)).join("/")}',
      );
    });
  }
  for (final platform in [
    AppPlatform.windows,
    AppPlatform.linux,
    AppPlatform.macos,
    AppPlatform.android,
  ]) {
    for (final code in languageNames.keys) {
      testWidgets('RF-21 ${platform.name} $code', (tester) async {
        final container = fixture(
          platform,
          AppPreferences.defaults.copyWith(localeCode: code),
        );
        final router = container.read(appRouterProvider);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final index = languageNames.keys.toList().indexOf(code);
        for (final wide in [false, true]) {
          final widths = wide
              ? [600, 768, 1024, 1280, 1440, 1920]
              : [320, 360, 390, 430];
          await tester.binding.setSurfaceSize(
            Size(widths[index % widths.length].toDouble(), 900),
          );
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: const EstabliSSHApp(),
            ),
          );
          await container
              .read(preferencesRepositoryProvider)
              .save(
                AppPreferences.defaults.copyWith(
                  localeCode: code,
                  themeMode: wide ? AppThemeMode.dark : AppThemeMode.light,
                ),
              );
          await tester.pumpAndSettle();
          final l = lookupAppLocalizations(Locale(code));
          for (final path in [
            'connections',
            'settings',
            'sessions',
            'keys',
            'known-hosts',
            'transfers',
            'terminal',
            'editor',
            'tunnels',
            'synchronization',
            'files',
          ]) {
            router.go('/$path');
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: path);
            if (path == 'settings') {
              expect(find.byType(LanguageSelector), findsOneWidget);
              expect(find.text(l.settingsLanguage), findsOneWidget);
            }
          }
        }
      });
    }
  }
  testWidgets('RF-18 cambia en vivo sin perder texto, selección ni servicios', (
    tester,
  ) async {
    final dispatcher = tester.binding.platformDispatcher;
    dispatcher.localesTestValue = const [Locale('ja'), Locale('fr', 'CA')];
    addTearDown(dispatcher.clearLocalesTestValue);
    final c = fixture(AppPlatform.android, AppPreferences.defaults);
    final router = c.read(appRouterProvider);
    final manager = c.read(sshSessionManagerProvider);
    final queue = c.read(transferQueueManagerProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: c, child: const EstabliSSHApp()),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('workspace-title'))).data,
      'Connexions',
    );
    dispatcher.localesTestValue = const [Locale('es')];
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('workspace-title'))).data,
      'Conexiones',
    );
    router.go('/editor');
    await tester.pumpAndSettle();
    final field = find.byType(EditableText).last;
    await tester.enterText(field, 'á文 · documento');
    final controller = tester.widget<EditableText>(field).controller;
    final value = controller.value;
    final tunnels = c.read(tunnelManagerProvider);
    final database = c.read(appDatabaseProvider);
    final remote = c.read(remoteFileSystemProvider);
    unawaited(router.push<void>('/settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Idioma del sistema'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('English'));
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Appearance'), findsOneWidget);
    dispatcher.localesTestValue = const [Locale('it')];
    await tester.pumpAndSettle();
    expect(find.text('Appearance'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(field).controller.value, value);
    expect(c.read(appRouterProvider), same(router));
    expect(c.read(sshSessionManagerProvider), same(manager));
    expect(c.read(transferQueueManagerProvider), same(queue));
    expect(c.read(tunnelManagerProvider), same(tunnels));
    expect(c.read(appDatabaseProvider), same(database));
    expect(c.read(remoteFileSystemProvider), same(remote));
  });
  for (final platform in AppPlatform.values) {
    testWidgets('RF-21 ampliación y formulario · ${platform.name}', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.binding.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(
        tester.binding.platformDispatcher.clearTextScaleFactorTestValue,
      );
      final c = fixture(
        platform,
        AppPreferences.defaults.copyWith(localeCode: 'de'),
      );
      final router = c.read(appRouterProvider);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: c, child: const EstabliSSHApp()),
      );
      await tester.pumpAndSettle();
      final l = lookupAppLocalizations(const Locale('de'));

      await tester.tap(find.text(l.connectionNewProfile));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(find.text(l.commonCancel), findsOneWidget);
      await tester.enterText(find.byType(EditableText).first, 'Profil · ' * 20);
      await c
          .read(preferencesRepositoryProvider)
          .save(AppPreferences.defaults.copyWith(localeCode: 'fr'));
      await tester.pumpAndSettle();
      expect(find.text('Annuler'), findsOneWidget);
      expect(find.text('Profil · ' * 20), findsOneWidget);
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      for (final route in [
        'sessions',
        'files',
        'terminal',
        'editor',
        'synchronization',
        'settings',
      ]) {
        router.go('/$route');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: route);
      }
      await tester.ensureVisible(find.byType(LanguageSelector));
      await tester.tap(find.text('Français'));
      await tester.pumpAndSettle();
      expect(find.text("Avañe'ẽ"), findsOneWidget);
    });
  }
  testWidgets(
    'RF-21 filtra, selecciona con teclado y mantiene el idioma elegido',
    (tester) async {
      final c = fixture(
        AppPlatform.android,
        AppPreferences.defaults.copyWith(localeCode: 'es'),
      );
      c.read(appRouterProvider).go('/settings');
      await tester.pumpWidget(
        UncontrolledProviderScope(container: c, child: const EstabliSSHApp()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Español'));
      await tester.pumpAndSettle();
      final selector = find.byType(LanguageSelector);
      final search = find.descendant(
        of: selector,
        matching: find.byType(EditableText),
      );
      await tester.enterText(search, 'yua');
      await tester.pumpAndSettle();
      expect(find.text('English'), findsNothing);
      expect(find.bySemanticsLabel(RegExp('Maaya')), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(c.read(localeCodeProvider), 'yua');
      expect(
        Localizations.localeOf(tester.element(selector)).languageCode,
        'yua',
      );
      expect(
        find.text(lookupAppLocalizations(const Locale('yua')).settingsLanguage),
        findsOneWidget,
      );
    },
  );
  testWidgets(
    'RF-18 mantiene selección y desplazamiento al localizar archivos',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final c = fixture(
        AppPlatform.android,
        AppPreferences.defaults.copyWith(localeCode: 'es'),
        entries: List.generate(
          80,
          (i) => FileEntry(
            name: 'Ж-${i.toString().padLeft(2, '0')}.txt',
            path: '/Ж-$i.txt',
            type: FileEntryType.file,
            size: 1024,
            modifiedAt: DateTime.utc(2026),
            isHidden: false,
            permissions: null,
          ),
        ),
      );
      c.read(appRouterProvider).go('/files');
      await tester.pumpWidget(
        UncontrolledProviderScope(container: c, child: const EstabliSSHApp()),
      );
      await tester.pumpAndSettle();
      final list = find
          .ancestor(of: find.text('Ж-00.txt'), matching: find.byType(ListView))
          .first;
      final scroll = Scrollable.of(tester.element(find.text('Ж-00.txt')));
      await tester.drag(list, const Offset(0, -600));
      await tester.pumpAndSettle();
      final check = find.byType(material.Checkbox).hitTestable().first;
      await tester.tap(check);
      await tester.pumpAndSettle();
      final offset = scroll.position.pixels;
      expect(offset, greaterThan(0));
      expect(tester.widget<material.Checkbox>(check).value, isTrue);
      await c
          .read(preferencesRepositoryProvider)
          .save(AppPreferences.defaults.copyWith(localeCode: 'uk'));
      await tester.pumpAndSettle();
      expect(scroll.position.pixels, closeTo(offset, 0.1));
      expect(
        find.text(lookupAppLocalizations(const Locale('uk')).selectedItems(1)),
        findsOneWidget,
      );
      expect(tester.widget<material.Checkbox>(check).value, isTrue);
    },
  );
  testWidgets('RF-18 restaura el sistema y revierte un fallo de escritura', (
    tester,
  ) async {
    final dispatcher = tester.binding.platformDispatcher;
    dispatcher.localesTestValue = const [Locale('fr')];
    addTearDown(dispatcher.clearLocalesTestValue);
    final c = fixture(
      AppPlatform.android,
      AppPreferences.defaults.copyWith(localeCode: 'en'),
    );
    c.read(appRouterProvider).go('/settings');
    await tester.pumpWidget(
      UncontrolledProviderScope(container: c, child: const EstabliSSHApp()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('System language'));
    await tester.pumpAndSettle();
    expect(c.read(localeCodeProvider), 'system');
    expect(find.text('Apparence'), findsOneWidget);
    final repo = c.read(preferencesRepositoryProvider);
    when(() => repo.save(any())).thenThrow(StateError('private'));
    await tester.tap(find.text('Langue du système'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('English'));
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(c.read(localeCodeProvider), 'system');
    expect(find.text('Langue du système'), findsOneWidget);
    expect(
      find.text(lookupAppLocalizations(const Locale('fr')).errorSave),
      findsOneWidget,
    );
    expect(find.textContaining('private'), findsNothing);
  });
  testWidgets(
    'RF-18 mantiene shell y decodifica UTF-8 dividido entre idiomas',
    (tester) async {
      final manager = _Manager();
      final shell = _Shell();
      final bytes = StreamController<Uint8List>();
      final done = Completer<void>();
      when(() => manager.openShellSession('test'))
          .thenAnswer((_) async => shell);
      when(() => shell.stdout).thenAnswer((_) => bytes.stream);
      when(() => shell.stderr).thenAnswer((_) => const Stream.empty());
      when(() => shell.done).thenAnswer((_) => done.future);
      final session = SshSession(
        id: 'test',
        profileId: 'test',
        profileAlias: 'RF-18',
        host: 'localhost',
        port: 22,
        username: 'test',
        state: SshSessionState.connected,
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      );
      final c = fixture(
        AppPlatform.android,
        AppPreferences.defaults.copyWith(localeCode: 'en'),
        manager: manager,
        sessions: [session],
      );
      final router = c.read(appRouterProvider);
      router.go('/terminal');
      await tester.pumpWidget(
        UncontrolledProviderScope(container: c, child: const EstabliSSHApp()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final data = utf8.encode('λ · ñ · Ж');
      bytes.add(Uint8List.fromList(data.take(1).toList()));
      await tester.pump();
      await c
          .read(preferencesRepositoryProvider)
          .save(AppPreferences.defaults.copyWith(localeCode: 'uk'));
      await tester.pumpAndSettle();
      bytes.add(Uint8List.fromList(data.skip(1).toList()));
      await tester.pumpAndSettle();
      final terminal = tester
          .widget<TerminalView>(find.byType(TerminalView))
          .terminal;
      expect(terminal.buffer.getText(), contains('λ · ñ · Ж'));
      terminal.resize(96, 30);
      verify(() => shell.resize(columns: 96, rows: 30)).called(1);
      verifyNever(shell.close);
      verify(() => manager.openShellSession('test')).called(1);
      done.complete();
      await bytes.close();
      await tester.pumpAndSettle();
    },
  );
  test(
    'RF-18 reinicia Drift sobre un archivo temporal y respeta es anterior',
    () async {
      final dir = await Directory.systemTemp.createTemp('locale-');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/db');
      for (final code in ['es', 'uk', 'system']) {
        final db = AppDatabase(executor: NativeDatabase(file));
        await DriftPreferencesRepository(db)
            .save(AppPreferences.defaults.copyWith(localeCode: code));
        await db.close();
        final reopened = AppDatabase(executor: NativeDatabase(file));
        expect(
          (await DriftPreferencesRepository(reopened).read()).localeCode,
          code,
        );
        await reopened.close();
      }
    },
  );
}
