import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/ssh_identity.dart';
import '../../domain/repositories/ssh_identity_repository.dart';

class DriftSshIdentityRepository implements SshIdentityRepository {
  DriftSshIdentityRepository(this._database);

  final AppDatabase _database;

  @override
  Stream<List<SshIdentity>> watchAll() {
    final query = _database.select(_database.identities)
      ..orderBy([(row) => OrderingTerm.asc(row.label)]);
    return query.watch().map(
      (rows) => rows.map(_toDomain).toList(growable: false),
    );
  }

  @override
  Future<SshIdentity?> getById(String id) async {
    final row = await (_database.select(
      _database.identities,
    )..where((tbl) => tbl.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<SshIdentity?> findByFingerprint(String fingerprint) async {
    final row = await (_database.select(
      _database.identities,
    )..where((tbl) => tbl.fingerprint.equals(fingerprint))).getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<void> save(SshIdentity identity) async {
    await _database
        .into(_database.identities)
        .insertOnConflictUpdate(
          IdentitiesCompanion(
            id: Value(identity.id),
            label: Value(identity.label.trim()),
            algorithm: Value(identity.algorithm),
            publicKey: Value(identity.publicKey),
            fingerprint: Value(identity.fingerprint),
            secretRef: Value(identity.secretReference),
            createdAt: Value(identity.createdAt.toUtc().millisecondsSinceEpoch),
          ),
        );
  }

  @override
  Future<void> delete(String id) async {
    await (_database.delete(
      _database.identities,
    )..where((tbl) => tbl.id.equals(id))).go();
  }

  SshIdentity _toDomain(Identity row) {
    return SshIdentity(
      id: row.id,
      label: row.label,
      algorithm: row.algorithm,
      publicKey: row.publicKey,
      fingerprint: row.fingerprint,
      secretReference: row.secretRef,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row.createdAt,
        isUtc: true,
      ),
    );
  }
}
