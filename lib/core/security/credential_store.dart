enum CredentialStoreAvailability { available, unavailable, locked }

abstract interface class CredentialStore {
  Future<CredentialStoreAvailability> availability();

  Future<void> writeSecret({
    required String reference,
    required String secretValue,
  });

  Future<String?> readSecret(String reference);

  Future<bool> containsReference(String reference);

  Future<void> deleteSecret(String reference);
}
