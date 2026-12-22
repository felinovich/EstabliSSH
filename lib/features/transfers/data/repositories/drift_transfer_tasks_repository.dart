import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/transfer_task.dart';
import '../../domain/repositories/transfer_tasks_repository.dart';

class DriftTransferTasksRepository implements TransferTasksRepository {
  DriftTransferTasksRepository(this._database);

  final AppDatabase _database;

  @override
  Stream<List<TransferTask>> watchAll() {
    final query = _database.select(_database.transfers)
      ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]);
    return query.watch().map(
      (rows) => rows.map(_toDomain).toList(growable: false),
    );
  }

  @override
  Future<TransferTask?> getById(String id) async {
    final row = await (_database.select(
      _database.transfers,
    )..where((tbl) => tbl.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<void> save(TransferTask task) async {
    await _database
        .into(_database.transfers)
        .insertOnConflictUpdate(
          TransfersCompanion(
            id: Value(task.id),
            batchId: Value(task.batchId),
            profileId: Value(task.profileId),
            hostFingerprint: Value(task.hostFingerprint),
            direction: Value(_direction(task.direction)),
            localLocation: Value(task.localLocation),
            remotePath: Value(task.remotePath),
            partialLocation: Value(task.partialLocation),
            sourceSignature: Value(task.sourceSignature),
            destinationSignature: Value(task.destinationSignature),
            totalBytes: Value(task.totalBytes),
            confirmedBytes: Value(task.confirmedBytes),
            state: Value(_state(task.state)),
            conflictPolicy: Value(_policy(task.conflictPolicy)),
            errorCode: Value(task.errorCode),
            updatedAt: Value(task.updatedAt.millisecondsSinceEpoch),
          ),
        );
  }

  @override
  Future<void> saveAll(Iterable<TransferTask> tasks) {
    return _database.batch((batch) {
      for (final task in tasks) {
        batch.insert(
          _database.transfers,
          TransfersCompanion(
            id: Value(task.id),
            batchId: Value(task.batchId),
            profileId: Value(task.profileId),
            hostFingerprint: Value(task.hostFingerprint),
            direction: Value(_direction(task.direction)),
            localLocation: Value(task.localLocation),
            remotePath: Value(task.remotePath),
            partialLocation: Value(task.partialLocation),
            sourceSignature: Value(task.sourceSignature),
            destinationSignature: Value(task.destinationSignature),
            totalBytes: Value(task.totalBytes),
            confirmedBytes: Value(task.confirmedBytes),
            state: Value(_state(task.state)),
            conflictPolicy: Value(_policy(task.conflictPolicy)),
            errorCode: Value(task.errorCode),
            updatedAt: Value(task.updatedAt.millisecondsSinceEpoch),
          ),
          mode: InsertMode.insertOrReplace,
        );
      }
    });
  }

  @override
  Future<void> updateProgress({
    required String id,
    required int confirmedBytes,
    int? totalBytes,
    TransferState? state,
    String? errorCode,
    bool clearError = false,
  }) async {
    await (_database.update(
      _database.transfers,
    )..where((tbl) => tbl.id.equals(id))).write(
      TransfersCompanion(
        confirmedBytes: Value(confirmedBytes),
        totalBytes: totalBytes == null
            ? const Value.absent()
            : Value(totalBytes),
        state: state == null ? const Value.absent() : Value(_state(state)),
        errorCode: clearError
            ? const Value(null)
            : (errorCode == null ? const Value.absent() : Value(errorCode)),
        updatedAt: Value(DateTime.now().toUtc().millisecondsSinceEpoch),
      ),
    );
  }

  @override
  Future<void> updateState({
    required String id,
    required TransferState state,
    String? errorCode,
    bool clearError = false,
  }) async {
    await (_database.update(
      _database.transfers,
    )..where((tbl) => tbl.id.equals(id))).write(
      TransfersCompanion(
        state: Value(_state(state)),
        errorCode: clearError
            ? const Value(null)
            : (errorCode == null ? const Value.absent() : Value(errorCode)),
        updatedAt: Value(DateTime.now().toUtc().millisecondsSinceEpoch),
      ),
    );
  }

  TransferTask _toDomain(Transfer row) {
    return TransferTask(
      id: row.id,
      batchId: row.batchId,
      profileId: row.profileId,
      hostFingerprint: row.hostFingerprint,
      direction: _toDirection(row.direction),
      localLocation: row.localLocation,
      remotePath: row.remotePath,
      partialLocation: row.partialLocation,
      sourceSignature: row.sourceSignature,
      destinationSignature: row.destinationSignature,
      totalBytes: row.totalBytes,
      confirmedBytes: row.confirmedBytes,
      state: _toState(row.state),
      conflictPolicy: _toPolicy(row.conflictPolicy),
      errorCode: row.errorCode,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        row.updatedAt,
        isUtc: true,
      ),
    );
  }

  String _direction(TransferDirection value) => switch (value) {
    TransferDirection.upload => 'upload',
    TransferDirection.download => 'download',
  };

  TransferDirection _toDirection(String value) => switch (value) {
    'upload' => TransferDirection.upload,
    _ => TransferDirection.download,
  };

  String _state(TransferState value) => value.name;

  TransferState _toState(String value) {
    return TransferState.values.firstWhere(
      (item) => item.name == value,
      orElse: () => TransferState.failed,
    );
  }

  String _policy(TransferConflictPolicy value) => value.name;

  TransferConflictPolicy _toPolicy(String value) {
    return TransferConflictPolicy.values.firstWhere(
      (item) => item.name == value,
      orElse: () => TransferConflictPolicy.ask,
    );
  }
}
