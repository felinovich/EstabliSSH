import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/connection_profile.dart';
import '../../domain/repositories/connection_profiles_repository.dart';

class DriftConnectionProfilesRepository
    implements ConnectionProfilesRepository {
  DriftConnectionProfilesRepository(this._database);

  final AppDatabase _database;

  @override
  Stream<List<ConnectionProfile>> watchProfiles({String searchTerm = ''}) {
    final normalizedSearch = searchTerm.trim().toLowerCase();
    final query = _database.select(_database.profiles)
      ..orderBy([(row) => OrderingTerm.asc(row.alias)]);
    if (normalizedSearch.isNotEmpty) {
      query.where(
        (row) =>
            row.alias.lower().contains(normalizedSearch) |
            row.host.lower().contains(normalizedSearch) |
            row.username.lower().contains(normalizedSearch),
      );
    }
    return query.watch().map(
      (rows) => rows.map(_toDomain).toList(growable: false),
    );
  }

  @override
  Future<ConnectionProfile?> getById(String id) async {
    final row = await (_database.select(
      _database.profiles,
    )..where((tbl) => tbl.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<void> save(ConnectionProfile profile) async {
    await _database
        .into(_database.profiles)
        .insertOnConflictUpdate(
          ProfilesCompanion(
            id: Value(profile.id),
            alias: Value(profile.alias.trim()),
            host: Value(profile.host.trim()),
            port: Value(profile.port),
            username: Value(profile.username.trim()),
            authKind: Value(_authKindToDb(profile.authenticationKind)),
            identityId: Value(profile.identityId),
            secretRef: Value(profile.secretReference),
            initialPath: Value(profile.initialPath?.trim()),
            updatedAt: Value(profile.updatedAt.toUtc().millisecondsSinceEpoch),
          ),
        );
  }

  @override
  Future<void> delete(String id) async {
    await (_database.delete(
      _database.profiles,
    )..where((tbl) => tbl.id.equals(id))).go();
  }

  @override
  Future<bool> isIdentityReferenced(String identityId) async {
    final row =
        await (_database.selectOnly(_database.profiles)
              ..addColumns([_database.profiles.id.count()])
              ..where(_database.profiles.identityId.equals(identityId)))
            .getSingle();
    final count = row.read(_database.profiles.id.count()) ?? 0;
    return count > 0;
  }

  @override
  Future<bool> isSecretReferenced(String secretReference) async {
    final row =
        await (_database.selectOnly(_database.profiles)
              ..addColumns([_database.profiles.id.count()])
              ..where(_database.profiles.secretRef.equals(secretReference)))
            .getSingle();
    final count = row.read(_database.profiles.id.count()) ?? 0;
    return count > 0;
  }

  ConnectionProfile _toDomain(Profile row) {
    return ConnectionProfile(
      id: row.id,
      alias: row.alias,
      host: row.host,
      port: row.port,
      username: row.username,
      authenticationKind: _authKindFromDb(row.authKind),
      identityId: row.identityId,
      secretReference: row.secretRef,
      initialPath: row.initialPath,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        row.updatedAt,
        isUtc: true,
      ),
    );
  }

  String _authKindToDb(AuthenticationKind kind) {
    switch (kind) {
      case AuthenticationKind.password:
        return 'password';
      case AuthenticationKind.key:
        return 'key';
      case AuthenticationKind.interactive:
        return 'interactive';
    }
  }

  AuthenticationKind _authKindFromDb(String value) {
    switch (value) {
      case 'password':
        return AuthenticationKind.password;
      case 'key':
        return AuthenticationKind.key;
      case 'interactive':
        return AuthenticationKind.interactive;
      default:
        return AuthenticationKind.password;
    }
  }
}
