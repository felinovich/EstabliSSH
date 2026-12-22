import '../entities/known_host_entry.dart';

abstract interface class KnownHostsRepository {
  Stream<List<KnownHostEntry>> watchAll();

  Future<HostVerificationDecision> evaluate({
    required String host,
    required int port,
    required String algorithm,
    required String publicKey,
    required String fingerprint,
  });

  Future<void> saveTrusted(KnownHostEntry entry);

  Future<void> revoke(KnownHostEntry entry);

  Future<void> replaceTrust({
    required KnownHostEntry previous,
    required KnownHostEntry replacement,
  });
}
