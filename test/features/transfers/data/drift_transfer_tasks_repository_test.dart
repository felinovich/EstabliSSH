import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:establissh/core/database/app_database.dart';
import 'package:establissh/features/transfers/data/repositories/drift_transfer_tasks_repository.dart';
import 'package:establissh/features/transfers/domain/entities/transfer_task.dart';

void main() {
  late AppDatabase database;
  late DriftTransferTasksRepository repository;

  setUp(() {
    database = AppDatabase(executor: NativeDatabase.memory());
    repository = DriftTransferTasksRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('guarda y observa tareas de transferencia', () async {
    await database
        .into(database.profiles)
        .insert(
          ProfilesCompanion(
            id: const Value('profile-1'),
            alias: const Value('P1'),
            host: const Value('host.local'),
            port: const Value(22),
            username: const Value('user'),
            authKind: const Value('password'),
            updatedAt: Value(DateTime.now().toUtc().millisecondsSinceEpoch),
          ),
        );
    final now = DateTime.now().toUtc();
    final task = TransferTask(
      id: 'transfer-1',
      batchId: 'batch-1',
      profileId: 'profile-1',
      hostFingerprint: 'host:22',
      direction: TransferDirection.upload,
      localLocation: '/tmp/a.txt',
      remotePath: '/remote/a.txt',
      partialLocation: '/remote/a.txt.establissh.part',
      sourceSignature: null,
      destinationSignature: null,
      totalBytes: 120,
      confirmedBytes: 0,
      state: TransferState.pending,
      conflictPolicy: TransferConflictPolicy.ask,
      errorCode: null,
      updatedAt: now,
    );

    await repository.save(task);

    final items = await repository.watchAll().first;
    expect(items, hasLength(1));
    expect(items.first.id, 'transfer-1');
    expect(items.first.state, TransferState.pending);
  });

  test('actualiza progreso y estado', () async {
    await database
        .into(database.profiles)
        .insert(
          ProfilesCompanion(
            id: const Value('profile-1'),
            alias: const Value('P1'),
            host: const Value('host.local'),
            port: const Value(22),
            username: const Value('user'),
            authKind: const Value('password'),
            updatedAt: Value(DateTime.now().toUtc().millisecondsSinceEpoch),
          ),
        );
    final now = DateTime.now().toUtc();
    await repository.save(
      TransferTask(
        id: 'transfer-2',
        batchId: 'batch-2',
        profileId: 'profile-1',
        hostFingerprint: 'host:22',
        direction: TransferDirection.download,
        localLocation: '/tmp/b.txt',
        remotePath: '/remote/b.txt',
        partialLocation: '/tmp/b.txt.part',
        sourceSignature: null,
        destinationSignature: null,
        totalBytes: 10,
        confirmedBytes: 0,
        state: TransferState.pending,
        conflictPolicy: TransferConflictPolicy.ask,
        errorCode: null,
        updatedAt: now,
      ),
    );

    await repository.updateProgress(
      id: 'transfer-2',
      confirmedBytes: 4,
      state: TransferState.running,
    );
    await repository.updateState(id: 'transfer-2', state: TransferState.failed);

    final item = await repository.getById('transfer-2');
    expect(item, isNot(equals(null)));
    expect(item!.confirmedBytes, 4);
    expect(item.state, TransferState.failed);
  });
}
