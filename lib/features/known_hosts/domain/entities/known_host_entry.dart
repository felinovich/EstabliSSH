enum HostTrustStatus { trusted, revoked }

class KnownHostEntry {
  const KnownHostEntry({
    required this.id,
    required this.host,
    required this.port,
    required this.algorithm,
    required this.publicKey,
    required this.fingerprint,
    required this.status,
    required this.decidedAt,
  });

  final String id;
  final String host;
  final int port;
  final String algorithm;
  final String publicKey;
  final String fingerprint;
  final HostTrustStatus status;
  final DateTime decidedAt;
}

enum HostVerificationResult {
  trusted,
  unknown,
  keyChanged,
  revoked,
  verificationError,
}

class HostVerificationDecision {
  const HostVerificationDecision({
    required this.result,
    this.currentTrusted,
    this.conflictingTrusted,
    this.revokedEntry,
  });

  final HostVerificationResult result;
  final KnownHostEntry? currentTrusted;
  final KnownHostEntry? conflictingTrusted;
  final KnownHostEntry? revokedEntry;
}
