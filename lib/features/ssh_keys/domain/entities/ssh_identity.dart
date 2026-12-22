class SshIdentity {
  const SshIdentity({
    required this.id,
    required this.label,
    required this.algorithm,
    required this.publicKey,
    required this.fingerprint,
    required this.createdAt,
    this.secretReference,
  });

  final String id;
  final String label;
  final String algorithm;
  final String publicKey;
  final String fingerprint;
  final String? secretReference;
  final DateTime createdAt;

  SshIdentity copyWith({
    String? id,
    String? label,
    String? algorithm,
    String? publicKey,
    String? fingerprint,
    String? secretReference,
    bool clearSecretReference = false,
    DateTime? createdAt,
  }) {
    return SshIdentity(
      id: id ?? this.id,
      label: label ?? this.label,
      algorithm: algorithm ?? this.algorithm,
      publicKey: publicKey ?? this.publicKey,
      fingerprint: fingerprint ?? this.fingerprint,
      secretReference: clearSecretReference
          ? null
          : (secretReference ?? this.secretReference),
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
