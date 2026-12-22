// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:establissh/features/sessions/data/adapters/dart_ssh_connection_factory.dart';
import 'package:establissh/features/sessions/domain/services/ssh_connection_factory.dart';
import 'package:establissh/core/utils/opaque_id.dart';

import '../integration_test/isolated_host.dart';

void main() {
  final key = readSshEnv('KEY_FILE');
  test(
    'RF-04/05/08/09 OpenSSH local con clave, Unicode e integridad',
    () async {
      final pem = await File(key).readAsString();
      Future<SshConnection> connect(String pin) =>
          const DartSshConnectionFactory().open(
            SshConnectionRequest(
              host: '127.0.0.1',
              port: testPort,
              username: readSshEnv('USER'),
              connectionTimeout: const Duration(seconds: 5),
              handshakeTimeout: const Duration(seconds: 5),
              authenticationTimeout: const Duration(seconds: 5),
              verifyHostKey: ({
                required algorithm,
                required fingerprint,
              }) async => fingerprint == pin,
              passwordRequest: () async => null,
              keyboardInteractiveRequest: null,
              privateKeys: [
                SshPrivateKeyCredential(privateKeyPem: pem, passphrase: null),
              ],
            ),
          );
      final wrong = await connect('invalid');
      try {
        await expectLater(wrong.authenticated, throwsA(anything));
      } finally {
        wrong.close();
      }
      final ssh = await connect(expectedFingerprint);
      addTearDown(ssh.close);
      await ssh.authenticated;
      final sftp = await ssh.openSftpClient();
      addTearDown(sftp.close);
      final root = newOpaqueId('prueba');
      await sftp.createDirectory(root);
      addTearDown(() => sftp.removeDirectory(root));
      for (final size in [0, 1048577]) {
        final path = '$root/ñ-$size';
        final data = Uint8List.fromList(List.generate(size, (i) => i % 251));
        await sftp.writeFileStream(path, Stream.value(data), exclusive: true);
        await expectLater(
          sftp.writeFileBytes(path, Uint8List(0), exclusive: true),
          throwsA(anything),
        );
        await sftp.rename(path, '$path.ok');
        await sftp.setPermissions('$path.ok', 0x180);
        final result = BytesBuilder();
        await for (final chunk in sftp.readFileStream('$path.ok')) {
          result.add(chunk);
        }
        await sftp.removeFile('$path.ok');
        expect(result.takeBytes(), orderedEquals(data));
      }
    },
    skip: !isolatedHostReady || key.isEmpty || readSshEnv('USER').isEmpty,
  );
}
