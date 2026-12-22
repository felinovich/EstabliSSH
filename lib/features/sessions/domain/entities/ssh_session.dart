enum SshSessionState {
  disconnected,
  connecting,
  verifyingIdentity,
  authenticating,
  connected,
  reconnecting,
  closing,
  error,
}

class SshSession {
  const SshSession({
    required this.id,
    required this.profileId,
    required this.profileAlias,
    required this.host,
    required this.port,
    required this.username,
    required this.state,
    required this.createdAt,
    required this.updatedAt,
    this.hostFingerprint,
    this.errorMessage,
  });

  final String id;
  final String profileId;
  final String profileAlias;
  final String host;
  final int port;
  final String username;
  final SshSessionState state;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? hostFingerprint;
  final String? errorMessage;

  bool get isActive =>
      state == SshSessionState.connecting ||
      state == SshSessionState.verifyingIdentity ||
      state == SshSessionState.authenticating ||
      state == SshSessionState.connected ||
      state == SshSessionState.reconnecting;

  SshSession copyWith({
    String? id,
    String? profileId,
    String? profileAlias,
    String? host,
    int? port,
    String? username,
    SshSessionState? state,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? hostFingerprint,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SshSession(
      id: id ?? this.id,
      profileId: profileId ?? this.profileId,
      profileAlias: profileAlias ?? this.profileAlias,
      host: host ?? this.host,
      port: port ?? this.port,
      username: username ?? this.username,
      state: state ?? this.state,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      hostFingerprint: hostFingerprint ?? this.hostFingerprint,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
