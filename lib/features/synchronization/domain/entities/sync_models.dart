enum SyncDirection { localToRemote, remoteToLocal }

enum SyncEntryKind { file, directory, symlink, other }

enum SyncAction {
  createDirectory,
  copyFile,
  updateFile,
  keep,
  exclude,
  conflict,
  unsupported,
}

enum SyncConflictPolicy { ask, overwriteDestination, skip }

class SyncExclusion {
  const SyncExclusion({required this.pattern});

  final String pattern;
}

class SyncConfiguration {
  const SyncConfiguration({
    required this.localRoot,
    required this.remoteRoot,
    required this.direction,
    required this.includeSubdirectories,
    required this.includeHidden,
    required this.conflictPolicy,
    required this.includePatterns,
    required this.excludePatterns,
  });

  final String localRoot;
  final String remoteRoot;
  final SyncDirection direction;
  final bool includeSubdirectories;
  final bool includeHidden;
  final SyncConflictPolicy conflictPolicy;
  final List<String> includePatterns;
  final List<String> excludePatterns;
}

class SyncEvidence {
  const SyncEvidence({
    required this.kind,
    required this.size,
    required this.modifiedAtMs,
  });

  final SyncEntryKind kind;
  final int? size;
  final int? modifiedAtMs;
}

class SyncEntry {
  const SyncEntry({
    required this.id,
    required this.relativePath,
    required this.sourcePath,
    required this.destinationPath,
    required this.kind,
    required this.action,
    required this.reason,
    required this.selected,
    required this.size,
    required this.sourceEvidence,
    required this.destinationEvidence,
  });

  final String id;
  final String relativePath;
  final String sourcePath;
  final String destinationPath;
  final SyncEntryKind kind;
  final SyncAction action;
  final String reason;
  final bool selected;
  final int? size;
  final SyncEvidence? sourceEvidence;
  final SyncEvidence? destinationEvidence;

  SyncEntry copyWith({SyncAction? action, bool? selected, String? reason}) {
    return SyncEntry(
      id: id,
      relativePath: relativePath,
      sourcePath: sourcePath,
      destinationPath: destinationPath,
      kind: kind,
      action: action ?? this.action,
      reason: reason ?? this.reason,
      selected: selected ?? this.selected,
      size: size,
      sourceEvidence: sourceEvidence,
      destinationEvidence: destinationEvidence,
    );
  }
}

class SyncPlan {
  const SyncPlan({
    required this.configuration,
    required this.entries,
    required this.generatedAt,
  });

  final SyncConfiguration configuration;
  final List<SyncEntry> entries;
  final DateTime generatedAt;
}

class SyncResult {
  const SyncResult({
    required this.compared,
    required this.queuedTransfers,
    required this.createdDirectories,
    required this.kept,
    required this.excluded,
    required this.conflicts,
    required this.errors,
    required this.cancelled,
    required this.bytesQueued,
    required this.duration,
    required this.messages,
    this.batchId,
  });

  final int compared;
  final int queuedTransfers;
  final int createdDirectories;
  final int kept;
  final int excluded;
  final int conflicts;
  final int errors;
  final int cancelled;
  final int bytesQueued;
  final Duration duration;
  final List<String> messages;
  final String? batchId;
}
