import '../../../../core/utils/opaque_id.dart';
import '../../domain/entities/known_host_entry.dart';
import '../../domain/repositories/known_hosts_repository.dart';

class KnownHostsService {
  KnownHostsService(this._repository);

  final KnownHostsRepository _repository;

  Future<void> trust({
    required String host,
    required int port,
    required String algorithm,
    required String publicKey,
    required String fingerprint,
  }) {
    final entry = KnownHostEntry(
      id: newOpaqueId('known_host'),
      host: host.trim(),
      port: port,
      algorithm: algorithm,
      publicKey: publicKey,
      fingerprint: fingerprint,
      status: HostTrustStatus.trusted,
      decidedAt: DateTime.now().toUtc(),
    );
    return _repository.saveTrusted(entry);
  }

  Future<void> revoke(KnownHostEntry entry) {
    final revoked = KnownHostEntry(
      id: entry.id,
      host: entry.host,
      port: entry.port,
      algorithm: entry.algorithm,
      publicKey: entry.publicKey,
      fingerprint: entry.fingerprint,
      status: HostTrustStatus.revoked,
      decidedAt: DateTime.now().toUtc(),
    );
    return _repository.revoke(revoked);
  }

  Future<void> replaceTrust({
    required KnownHostEntry previous,
    required String newAlgorithm,
    required String newPublicKey,
    required String newFingerprint,
  }) {
    final replacement = KnownHostEntry(
      id: newOpaqueId('known_host'),
      host: previous.host,
      port: previous.port,
      algorithm: newAlgorithm,
      publicKey: newPublicKey,
      fingerprint: newFingerprint,
      status: HostTrustStatus.trusted,
      decidedAt: DateTime.now().toUtc(),
    );
    return _repository.replaceTrust(
      previous: previous,
      replacement: replacement,
    );
  }
}
