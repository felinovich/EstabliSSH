enum TransferDirection { upload, download }

enum TransferState {
  pending,
  preparing,
  running,
  paused,
  attention,
  cancelling,
  failed,
  completed,
  skipped,
  cancelled,
}

enum TransferConflictPolicy { ask, skip, rename, replace }

class TransferTask {
  const TransferTask({
    required this.id,
    required this.batchId,
    required this.profileId,
    required this.hostFingerprint,
    required this.direction,
    required this.localLocation,
    required this.remotePath,
    required this.partialLocation,
    required this.sourceSignature,
    required this.destinationSignature,
    required this.totalBytes,
    required this.confirmedBytes,
    required this.state,
    required this.conflictPolicy,
    required this.errorCode,
    required this.updatedAt,
  });

  final String id;
  final String batchId;
  final String profileId;
  final String hostFingerprint;
  final TransferDirection direction;
  final String localLocation;
  final String remotePath;
  final String? partialLocation;
  final String? sourceSignature;
  final String? destinationSignature;
  final int? totalBytes;
  final int confirmedBytes;
  final TransferState state;
  final TransferConflictPolicy conflictPolicy;
  final String? errorCode;
  final DateTime updatedAt;

  TransferTask copyWith({
    int? totalBytes,
    int? confirmedBytes,
    TransferState? state,
    TransferConflictPolicy? conflictPolicy,
    String? errorCode,
    bool clearError = false,
    DateTime? updatedAt,
  }) {
    return TransferTask(
      id: id,
      batchId: batchId,
      profileId: profileId,
      hostFingerprint: hostFingerprint,
      direction: direction,
      localLocation: localLocation,
      remotePath: remotePath,
      partialLocation: partialLocation,
      sourceSignature: sourceSignature,
      destinationSignature: destinationSignature,
      totalBytes: totalBytes ?? this.totalBytes,
      confirmedBytes: confirmedBytes ?? this.confirmedBytes,
      state: state ?? this.state,
      conflictPolicy: conflictPolicy ?? this.conflictPolicy,
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
