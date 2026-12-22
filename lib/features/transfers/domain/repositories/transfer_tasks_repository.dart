import '../entities/transfer_task.dart';

abstract interface class TransferTasksRepository {
  Stream<List<TransferTask>> watchAll();
  Future<void> save(TransferTask task);
  Future<void> saveAll(Iterable<TransferTask> tasks);
  Future<void> updateProgress({
    required String id,
    required int confirmedBytes,
    int? totalBytes,
    TransferState? state,
    String? errorCode,
    bool clearError = false,
  });
  Future<void> updateState({
    required String id,
    required TransferState state,
    String? errorCode,
    bool clearError = false,
  });
  Future<TransferTask?> getById(String id);
}
