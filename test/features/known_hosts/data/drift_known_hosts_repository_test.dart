import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:establissh/core/database/app_database.dart';
import 'package:establissh/features/known_hosts/data/repositories/drift_known_hosts_repository.dart';
import 'package:establissh/features/known_hosts/domain/entities/known_host_entry.dart';

void main() {
  late AppDatabase database;
  late DriftKnownHostsRepository repository;

  setUp(() {
    database = AppDatabase(executor: NativeDatabase.memory());
    repository = DriftKnownHostsRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('detecta servidor desconocido', () async {
    final result = await repository.evaluate(
      host: 'server.local',
      port: 22,
      algorithm: 'ssh-ed25519',
      publicKey: 'key-1',
      fingerprint: 'SHA256:a',
    );
    expect(result.result, HostVerificationResult.unknown);
  });

  test('detecta clave cambiada para mismo host y puerto', () async {
    await repository.saveTrusted(
      KnownHostEntry(
        id: 'known-1',
        host: 'server.local',
        port: 22,
        algorithm: 'ssh-ed25519',
        publicKey: 'key-1',
        fingerprint: 'SHA256:a',
        status: HostTrustStatus.trusted,
        decidedAt: DateTime.now().toUtc(),
      ),
    );

    final result = await repository.evaluate(
      host: 'server.local',
      port: 22,
      algorithm: 'ssh-ed25519',
      publicKey: 'key-2',
      fingerprint: 'SHA256:b',
    );

    expect(result.result, HostVerificationResult.keyChanged);
    expect(result.conflictingTrusted, isNotNull);
  });
}
