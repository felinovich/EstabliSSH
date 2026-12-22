import '../entities/ssh_identity.dart';

abstract interface class SshIdentityRepository {
  Stream<List<SshIdentity>> watchAll();

  Future<SshIdentity?> getById(String id);

  Future<SshIdentity?> findByFingerprint(String fingerprint);

  Future<void> save(SshIdentity identity);

  Future<void> delete(String id);
}
