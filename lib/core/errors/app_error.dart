class PermissionDenied implements Exception {
  const PermissionDenied();
}

enum AppErrorKind {
  initialization,
  unsupportedPlatform,
  unavailableCapability,
  unknown,
}

class AppError implements Exception {
  const AppError({required this.kind, required this.message});

  final AppErrorKind kind;
  final String message;

  @override
  String toString() => message;
}
