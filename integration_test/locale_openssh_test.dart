import 'dart:io';
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:establissh/app/bootstrap.dart';
import 'package:establissh/app/providers.dart';
import 'package:establissh/app/routing/app_router.dart';
import 'package:establissh/core/database/app_database.dart' show AppDatabase;
import 'package:establissh/core/filesystem/file_list_options.dart';
import 'package:establissh/core/security/flutter_secure_credential_store.dart';
import 'package:establissh/core/utils/opaque_id.dart';
import 'package:establissh/features/connections/domain/entities/connection_profile.dart';
import 'package:establissh/features/local_files/data/adapters/dart_io_local_file_system.dart';
import 'package:establissh/features/sessions/domain/entities/ssh_session.dart';
import 'package:establissh/features/sessions/domain/repositories/ssh_session_manager.dart';
import 'package:establissh/features/settings/data/repositories/drift_preferences_repository.dart';
import 'package:establissh/features/transfers/domain/entities/transfer_task.dart';
import 'package:establissh/features/tunnels/domain/entities/tunnel_configuration.dart';
import 'package:establissh/features/tunnels/domain/entities/tunnel_state.dart';
import 'package:establissh/features/tunnels/domain/entities/tunnel_type.dart';
import 'package:establissh/l10n/app_localizations.dart';
import 'package:path/path.dart' as p;

import 'isolated_host.dart';

class _TemporaryFiles extends DartIoLocalFileSystem {
  const _TemporaryFiles(this.root);
  final String root;
  @override
  Future<String> resolveInitialDirectory() async => root;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final host = readSshEnv('HOST');
  final username = readSshEnv('USER');
  final password = readSshEnv('PASSWORD');
  final root = readSshEnv('REMOTE_DIR');
  testWidgets(
    'RF-18 · continuidad SSH, SFTP, túnel, terminal, edición y plan',
    (tester) async {
      final dir = await Directory.systemTemp.createTemp('establissh-locale-');
      final local = await Directory(p.join(dir.path, 'local')).create();
      final dbPath = File(p.join(dir.path, 'test.sqlite'));
      final db = AppDatabase(executor: NativeDatabase(dbPath));
      final store = InMemoryCredentialStore();
      final c = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          credentialStoreProvider.overrideWithValue(store),
          localFileSystemProvider.overrideWithValue(
            _TemporaryFiles(local.path),
          ),
        ],
      );
      addTearDown(() async {
        c.dispose();
        await db.close();
        await dir.delete(recursive: true);
      });
      final router = c.read(appRouterProvider);
      final prefs = c.read(preferencesRepositoryProvider);
      final manager = c.read(sshSessionManagerProvider);
      final remote = c.read(remoteFileSystemProvider);
      await store.writeSecret(reference: 'test', secretValue: password);
      const id = 'rf18';
      await c
          .read(connectionProfilesRepositoryProvider)
          .save(
            ConnectionProfile(
              id: id,
              alias: 'RF-18',
              host: host,
              port: testPort,
              username: username,
              authenticationKind: AuthenticationKind.password,
              secretReference: 'test',
              initialPath: root,
              updatedAt: DateTime.now().toUtc(),
            ),
          );
      await tester.pumpWidget(
        UncontrolledProviderScope(container: c, child: const EstabliSSHApp()),
      );
      await tester.pumpAndSettle();
      c.listen(sshSessionsProvider, (_, _) {}, fireImmediately: true);
      final session = await manager.connect(
        ConnectSessionInput(
          profileId: id,
          hostVerificationPrompt: verifyTestHost,
        ),
      );
      final sid = session.id;
      final subdir = newOpaqueId('rf18');
      final path = p.posix.join(root, subdir);
      final remoteFile = p.posix.join(path, 'é.txt');
      final text = 'á · Ελληνικά · Українська\n' * 65536;
      final file = await File(p.join(local.path, 'é.txt')).writeAsString(text);
      await remote.createDirectory(
        sessionId: sid,
        parentPath: root,
        name: subdir,
      );
      addTearDown(() async {
        await manager.withSftpClient(sid, (sftp) async {
          for (final item in await sftp.listDirectory(path)) {
            if (['é.txt', 'é.txt.establissh.part'].contains(item.filename)) {
              await sftp.removeFile(p.posix.join(path, item.filename));
            }
          }
          await sftp.removeDirectory(path);
        });
        await manager.disconnect(sid);
      });
      Future<void> change(String code) async {
        await prefs.save((await prefs.read()).copyWith(localeCode: code));
        await tester.pumpAndSettle();
        expect(c.read(localeCodeProvider), code);
        expect(manager.getSession(sid)?.state, SshSessionState.connected);
        expect(c.read(appRouterProvider), same(router));
      }

      router.go('/files');
      await tester.pumpAndSettle();
      expect(
        (await remote.listDirectory(
          sessionId: sid,
          path: path,
          options: const FileListOptions(),
        )).entries,
        isEmpty,
      );
      final tunnels = c.read(tunnelManagerProvider);
      final loopback = InternetAddress.loopbackIPv4;
      final probe = await ServerSocket.bind(loopback, 0);
      final port = probe.port;
      await probe.close();
      final now = DateTime.now().toUtc();
      final config = await tunnels.saveConfiguration(
        TunnelConfiguration(
          id: newOpaqueId('rf18'),
          name: 'RF-18',
          profileId: id,
          type: TunnelType.local,
          listenAddress: loopback.address,
          listenPort: port,
          destinationAddress: loopback.address,
          destinationPort: testPort,
          allowExternalExposure: false,
          createdAt: now,
          updatedAt: now,
        ),
      );
      final active = await tunnels.startTunnel(
        configurationId: config.id,
        sessionId: sid,
      );
      try {
        expect(active.state, TunnelState.active);
        await change('fr');
        expect(c.read(tunnelManagerProvider), same(tunnels));
        expect(tunnels.getTunnelSession(config.id), same(active));
        expect(
          (await remote.listDirectory(
            sessionId: sid,
            path: path,
            options: const FileListOptions(),
          )).entries,
          isEmpty,
        );
      } finally {
        await tunnels.stopTunnel(config.id);
      }
      final repo = c.read(transferTasksRepositoryProvider);
      final running = repo.watchAll().firstWhere(
        (tasks) => tasks.any((t) => t.state == TransferState.running),
      );
      await c
          .read(transferQueueManagerProvider)
          .enqueueUploads(
            sessionId: sid,
            profileId: id,
            hostFingerprint: expectedFingerprint,
            localPaths: [file.path],
            remoteDirectory: path,
          );
      await running.timeout(const Duration(seconds: 15));
      await change('de');
      final done = await repo
          .watchAll()
          .firstWhere(
            (tasks) => tasks.any((t) => t.state == TransferState.completed),
          )
          .timeout(const Duration(minutes: 1));
      expect(done.single.confirmedBytes, utf8.encode(text).length);
      final shell = await manager.openShellSession(sid);
      var closed = false;
      shell.done.then((_) {
        closed = true;
      });
      await change('en');
      expect(closed, isFalse);
      shell.close();
      router.go('/editor');
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText).first, remoteFile);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final editor = find.byType(EditableText).last;
      expect(
        tester.widget<EditableText>(editor).controller.text == text,
        isTrue,
      );
      await tester.enterText(editor, 'edición sin guardar');
      await change('uk');
      expect(
        tester.widget<EditableText>(editor).controller.text,
        'edición sin guardar',
      );
      expect(
        await manager.withSftpClient(
          sid,
          (sftp) async =>
              utf8.decode(await sftp.readFileBytes(remoteFile)) == text,
        ),
        isTrue,
      );
      router.go('/synchronization');
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText).at(0), local.path);
      await tester.enterText(find.byType(EditableText).at(1), path);
      final compare = find.text(
        lookupAppLocalizations(const Locale('uk')).syncCompare,
      );
      await tester.ensureVisible(compare);
      await tester.tap(compare);
      await tester.pumpAndSettle();
      expect(find.textContaining('é.txt'), findsWidgets);
      await change('it');
      expect(find.textContaining('é.txt'), findsWidgets);
      expect(
        (await c.read(knownHostsRepositoryProvider).watchAll().first)
            .single
            .fingerprint,
        expectedFingerprint,
      );
      expect(await store.readSecret('test') == password, isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
      final reopened = AppDatabase(executor: NativeDatabase(dbPath));
      try {
        expect(
          (await DriftPreferencesRepository(reopened).read()).localeCode,
          'it',
        );
      } finally {
        await reopened.close();
      }
    },
    skip:
        !isolatedHostReady ||
        host.isEmpty ||
        username.isEmpty ||
        password.isEmpty ||
        !p.posix.isAbsolute(root) ||
        root == '/',
  );
}
