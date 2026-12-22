import '../entities/connection_profile.dart';

abstract interface class ConnectionProfilesRepository {
  Stream<List<ConnectionProfile>> watchProfiles({String searchTerm = ''});

  Future<ConnectionProfile?> getById(String id);

  Future<void> save(ConnectionProfile profile);

  Future<void> delete(String id);

  Future<bool> isIdentityReferenced(String identityId);

  Future<bool> isSecretReferenced(String secretReference);
}
