import 'dart:io';
import 'dart:ui' as ui;

import 'package:establissh/app/bootstrap.dart';
import 'package:establissh/app/routing/app_router.dart';
import 'package:establissh/core/filesystem/directory_listing.dart';
import 'package:establissh/core/filesystem/file_entry.dart';
import 'package:establissh/core/filesystem/file_list_options.dart';
import 'package:establissh/core/platform/app_platform.dart';
import 'package:establissh/core/theme/app_theme_mode.dart';
import 'package:establissh/features/connections/domain/entities/connection_profile.dart';
import 'package:establissh/features/connections/domain/repositories/connection_profiles_repository.dart';
import 'package:establissh/features/remote_files/domain/repositories/remote_file_system.dart';
import 'package:establissh/features/sessions/domain/entities/session_prompts.dart';
import 'package:establissh/features/sessions/domain/entities/ssh_session.dart';
import 'package:establissh/features/sessions/domain/repositories/ssh_session_manager.dart';
import 'package:establissh/features/sessions/domain/services/ssh_connection_factory.dart';
import 'package:establissh/features/settings/domain/entities/app_preferences.dart';
import 'package:establissh/features/transfers/domain/entities/transfer_task.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart' as m;
import 'package:mocktail/mocktail.dart';

import 'localization_test.dart' show fixture;

class _Manager extends Mock implements SshSessionManager {
  final client = _Client();
  @override
  Future<T> withSftpClient<T>(
    String sessionId,
    Future<T> Function(SshSftpClient client) action,
  ) => action(client);
}

class _Client extends Mock implements SshSftpClient {}

class _Remote extends Mock implements RemoteFileSystem {}

class _Profiles extends Mock implements ConnectionProfilesRepository {}

void main() {
  const output = String.fromEnvironment('UI_OUTPUT');
  setUpAll(() async {
    await initializeDateFormatting();
    registerFallbackValue(AppPreferences.defaults);
    registerFallbackValue(const FileListOptions());
    registerFallbackValue(const ConnectSessionInput(profileId: 'lab'));

    if (output.isNotEmpty) {
      for (final name in [
        'Roboto',
        'CupertinoSystemText',
        'CupertinoSystemDisplay',
        '.SF Pro Text',
        'monospace',
        'Arial',
        'MaterialIcons',
      ]) {
        final file = File(
          name == 'MaterialIcons'
              ? 'build/unit_test_assets/fonts/MaterialIcons-Regular.otf'
              : name == 'monospace'
              ? '/System/Library/Fonts/Supplemental/Courier New.ttf'
              : '/System/Library/Fonts/Supplemental/Arial.ttf',
        );
        if (file.existsSync()) {
          await (FontLoader(
            name,
          )..addFont(file.readAsBytes().then(ByteData.sublistView))).load();
        }
      }
    }
  });
  for (final width in [1280, 1024, 390]) {
    for (final dark in [false, true]) {
      for (final populated in [false, true]) {
        testWidgets('RF-01 rutas $width oscuro $dark datos $populated', (
          t,
        ) async {
          t.view.devicePixelRatio = 1;
          t.view.physicalSize = Size(
            width.toDouble(),
            width == 1280
                ? 800
                : width == 1024
                ? 768
                : 844,
          );
          addTearDown(t.view.reset);
          final entries = [
            for (final name in [
              'Documentos',
              'Proyectos',
              'index.html',
              'estilos.css',
              'informe.pdf',
              'notas.txt',
              'config.json',
              'README.md',
            ])
              FileEntry(
                name: name,
                path: '/$name',
                type: name.contains('.')
                    ? FileEntryType.file
                    : FileEntryType.directory,
                size: name.contains('.') ? 12411 : null,
                modifiedAt: DateTime.utc(2026),
                isHidden: false,
                permissions: null,
              ),
          ];
          final key = GlobalKey();
          Future<void> capture(String path) async {
            if (output.isEmpty) return;
            await t.runAsync(() async {
              await Future.wait([
                for (final image in t.widgetList<Image>(find.byType(Image)))
                  precacheImage(image.image, key.currentContext!),
              ]);
            });
            await t.pump();
            await t.runAsync(() async {
              final image =
                  await (key.currentContext!.findRenderObject()!
                          as RenderRepaintBoundary)
                      .toImage();
              final data = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              await File('$output/$width-${dark ? "dark" : "light"}-$path.png')
                  .writeAsBytes(data!.buffer.asUint8List());
              image.dispose();
            });
          }

          if (!populated) {
            final c = fixture(
              width == 390 ? AppPlatform.android : AppPlatform.macos,
              AppPreferences.defaults.copyWith(
                localeCode: 'es',
                themeMode: dark ? AppThemeMode.dark : AppThemeMode.light,
              ),
              entries: entries,
            );
            await t.pumpWidget(
              RepaintBoundary(
                key: key,
                child: UncontrolledProviderScope(
                  container: c,
                  child: const EstabliSSHApp(),
                ),
              ),
            );
            for (final path in [
              'connections',
              'files',
              'transfers',
              'terminal',
              'editor',
              'tunnels',
              'synchronization',
              'settings',
              'sessions',
              'keys',
              'known-hosts',
            ]) {
              c.read(appRouterProvider).go('/$path');
              await t.pumpAndSettle();
              expect(t.takeException(), isNull, reason: path);
              await capture(path);
              if (path == 'settings') {
                final licenses = find.text('Licencias de terceros');
                await t.ensureVisible(licenses);
                await t.pumpAndSettle();
                await capture('about');
                await t.tap(licenses);
                await t.pumpAndSettle();
                expect(find.byType(m.LicensePage), findsOneWidget);
                Navigator.of(t.element(find.byType(m.LicensePage))).pop();
                await t.pumpAndSettle();
              }
            }

            return;
          }
          final manager = _Manager();
          final client = manager.client;
          final remote = _Remote();
          final repo = _Profiles();
          final date = DateTime.utc(2026);
          final profile = ConnectionProfile(
            id: 'lab',
            alias: 'Laboratorio',
            host: 'lab.test',
            port: 22,
            username: 'demo',
            authenticationKind: AuthenticationKind.password,
            updatedAt: date,
          );
          final session = SshSession(
            id: 'lab',
            profileId: 'lab',
            profileAlias: profile.alias,
            host: profile.host,
            port: 22,
            username: profile.username,
            state: SshSessionState.connected,
            createdAt: date,
            updatedAt: date,
          );
          when(() => repo.getById('lab')).thenAnswer((_) async => profile);
          when(() => remote.resolveInitialDirectory(sessionId: 'lab'))
              .thenAnswer((_) async => '/srv/demo');
          when(
            () => remote.listDirectory(
              sessionId: 'lab',
              path: '/srv/demo',
              options: any(named: 'options'),
            ),
          ).thenAnswer(
            (_) async => DirectoryListing(
              path: '/srv/demo',
              loadedAt: date,
              entries: [
                for (final name in [
                  'assets',
                  'public',
                  'index.html',
                  'estilos.css',
                  'config.json',
                  'server.log',
                ])
                  FileEntry(
                    name: name,
                    path: '/srv/demo/$name',
                    type: name.contains('.')
                        ? FileEntryType.file
                        : FileEntryType.directory,
                    size: name.contains('.') ? 5120 : null,
                    modifiedAt: date,
                    isHidden: false,
                    permissions: null,
                  ),
              ],
            ),
          );
          when(manager.watchSessions)
              .thenAnswer((_) => Stream.value([session]));
          final scenario = fixture(
            width == 390 ? AppPlatform.android : AppPlatform.macos,
            AppPreferences.defaults.copyWith(
              localeCode: 'es',
              themeMode: dark ? AppThemeMode.dark : AppThemeMode.light,
            ),
            manager: manager,
            profiles: [profile],
            sessions: [session],
            repository: repo,
            remote: remote,
            entries: entries,
            transfers: [
              for (final state in [
                TransferState.attention,
                TransferState.failed,
                TransferState.running,
                TransferState.completed,
              ])
                TransferTask(
                  id: state.name,
                  batchId: 'demo-000${state.index}',
                  profileId: 'lab',
                  hostFingerprint: 'test',
                  direction: TransferDirection.upload,
                  localLocation: '/demo/${state.index}.txt',
                  remotePath: '/srv/demo/${state.index}.txt',
                  partialLocation: null,
                  sourceSignature: null,
                  destinationSignature: null,
                  totalBytes: 4096,
                  confirmedBytes: state == TransferState.completed
                      ? 4096
                      : 1536,
                  state: state,
                  conflictPolicy: TransferConflictPolicy.ask,
                  errorCode: state == TransferState.attention
                      ? 'conflict'
                      : state == TransferState.failed
                      ? 'interrupted'
                      : null,
                  updatedAt: date,
                ),
            ],
          );
          await t.pumpWidget(const SizedBox.shrink());
          await t.pumpWidget(
            RepaintBoundary(
              key: key,
              child: UncontrolledProviderScope(
                container: scenario,
                child: const EstabliSSHApp(),
              ),
            ),
          );
          final router = scenario.read(appRouterProvider);
          await t.pumpAndSettle();
          await capture('profiles');
          await t.tap(find.text('Nuevo perfil'));
          await t.pumpAndSettle();
          await capture('profile-form');
          await t.tap(find.text('Cancelar'));
          await t.pumpAndSettle();
          router.go('/tunnels');
          await t.pumpAndSettle();
          await t.tap(find.text('Nuevo túnel'));
          await t.pumpAndSettle();
          expect(find.text('127.0.0.1'), findsOneWidget);
          await capture('tunnel-form');
          await t.tap(find.text('Cancelar'));
          await t.pumpAndSettle();
          router.go('/files');
          await t.pumpAndSettle();
          await t.tap(find.byType(m.Checkbox).hitTestable().first);
          await t.pumpAndSettle();
          await capture('explorer');
          await t.tap(
            find.byType(m.PopupMenuButton<VoidCallback>).hitTestable().first,
          );
          await t.pumpAndSettle();
          expect(find.text('Nueva carpeta'), findsOneWidget);
          await t.sendKeyEvent(LogicalKeyboardKey.escape);
          await t.pumpAndSettle();
          expect(find.text('Nueva carpeta'), findsNothing);
          if (width == 390) {
            await t.tap(find.text('Remoto').hitTestable().first);
            await t.pumpAndSettle();
            expect(find.text('assets'), findsOneWidget);
            await t.tap(find.text('Local').hitTestable().first);
            await t.pumpAndSettle();
            expect(
              t.widget<m.Checkbox>(find.byType(m.Checkbox).first).value,
              isTrue,
            );
          }
          if (width == 1024) {
            t.view.physicalSize = const Size(390, 844);
            await t.pumpAndSettle();
            expect(
              t.widget<m.Checkbox>(find.byType(m.Checkbox).first).value,
              isTrue,
            );
            t.view.physicalSize = const Size(1024, 768);
            await t.pumpAndSettle();
            expect(
              t.widget<m.Checkbox>(find.byType(m.Checkbox).first).value,
              isTrue,
            );
          }
          await t.tap(find.byKey(const ValueKey('nav-/transfers')));
          await t.pumpAndSettle();
          expect(find.text('Conflicto'), findsOneWidget);
          await capture('conflict-interrupted');
          router.go('/sessions');
          await t.pumpAndSettle();
          for (final reason in [
            HostVerificationReason.unknown,
            HostVerificationReason.keyChanged,
          ]) {
            when(() => manager.connect(any())).thenAnswer((call) async {
              final input =
                  call.positionalArguments.first as ConnectSessionInput;
              final action = await input.hostVerificationPrompt!(
                HostVerificationPrompt(
                  host: 'lab.test',
                  port: 22,
                  algorithm: 'ssh-ed25519',
                  fingerprint:
                      'SHA256:AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA',
                  previousFingerprint:
                      'SHA256:BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB',
                  reason: reason,
                ),
              );
              expect(action, HostVerificationAction.reject);
              throw Exception();
            });
            await t.ensureVisible(find.text('Conectar'));
            await t.tap(find.text('Conectar'));
            await t.pumpAndSettle();
            expect(
              find.text('Confiar y conectar'),
              reason == HostVerificationReason.unknown
                  ? findsOneWidget
                  : findsNothing,
            );
            await capture('identity-${reason.name}');
            await t.tap(find.text('Cancelar'));
            await t.pumpAndSettle();
            expect(find.text('No se pudo conectar'), findsOneWidget);
            await capture('connection-error');
            if (find.text('Aceptar').evaluate().isNotEmpty) {
              await t.tap(find.text('Aceptar'));
            } else {
              await t.pump(const Duration(seconds: 6));
            }
            await t.pumpAndSettle();
          }
          router.go('/editor');
          await t.pumpAndSettle();
          final bytes = Uint8List.fromList('port = 8080'.codeUnits);
          when(() => client.stat('/srv/demo/config', followLink: false))
              .thenAnswer(
                (_) async => SshSftpAttributes(
                  type: SshSftpEntryType.file,
                  size: bytes.length,
                  modifyTime: date,
                  permissions: null,
                ),
              );
          when(
            () => client.readFileStream(
              '/srv/demo/config',
              length: bytes.length + 1,
            ),
          ).thenAnswer((_) => Stream.value(bytes));
          await t.enterText(find.byType(m.TextField).first, '/srv/demo/config');
          await t.tap(find.text('Abrir'));
          await t.pumpAndSettle();
          await capture('editor-loaded');
          expect(find.text('port = 8080'), findsOneWidget);
          await t.enterText(find.byType(m.TextField).last, 'port = 8081');
          await t.tap(find.text('Abrir'));
          await t.pumpAndSettle();
          expect(
            find.text('¿Descartar los cambios sin guardar?'),
            findsOneWidget,
          );
          await capture('unsaved');
          await t.tap(find.text('Cancelar'));
          await t.pumpAndSettle();
          expect(find.text('port = 8081'), findsOneWidget);
          await t.tap(find.byTooltip('Configuración').hitTestable().first);
          await t.pumpAndSettle();
          expect(find.text('Apariencia'), findsOneWidget);
          await t.tap(find.byKey(const ValueKey('nav-/files')));
          await t.pumpAndSettle();
          expect(
            find.text('¿Descartar los cambios sin guardar?'),
            findsOneWidget,
          );
          await t.sendKeyEvent(LogicalKeyboardKey.escape);
          await t.pumpAndSettle();
          expect(find.text('port = 8081'), findsOneWidget);
          expect(FocusManager.instance.primaryFocus, isNotNull);
        });
      }
    }
  }
}
