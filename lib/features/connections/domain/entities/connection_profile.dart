enum AuthenticationKind { password, key, interactive }

class ConnectionProfile {
  const ConnectionProfile({
    required this.id,
    required this.alias,
    required this.host,
    required this.port,
    required this.username,
    required this.authenticationKind,
    required this.updatedAt,
    this.identityId,
    this.secretReference,
    this.initialPath,
  });

  final String id;
  final String alias;
  final String host;
  final int port;
  final String username;
  final AuthenticationKind authenticationKind;
  final String? identityId;
  final String? secretReference;
  final String? initialPath;
  final DateTime updatedAt;

  ConnectionProfile copyWith({
    String? id,
    String? alias,
    String? host,
    int? port,
    String? username,
    AuthenticationKind? authenticationKind,
    String? identityId,
    bool clearIdentityId = false,
    String? secretReference,
    bool clearSecretReference = false,
    String? initialPath,
    bool clearInitialPath = false,
    DateTime? updatedAt,
  }) {
    return ConnectionProfile(
      id: id ?? this.id,
      alias: alias ?? this.alias,
      host: host ?? this.host,
      port: port ?? this.port,
      username: username ?? this.username,
      authenticationKind: authenticationKind ?? this.authenticationKind,
      identityId: clearIdentityId ? null : (identityId ?? this.identityId),
      secretReference: clearSecretReference
          ? null
          : (secretReference ?? this.secretReference),
      initialPath: clearInitialPath ? null : (initialPath ?? this.initialPath),
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
