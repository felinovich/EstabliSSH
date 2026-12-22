import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/known_host_entry.dart';
import '../../domain/repositories/known_hosts_repository.dart';

class DriftKnownHostsRepository implements KnownHostsRepository {
  DriftKnownHostsRepository(this._database);

  final AppDatabase _database;

  @override
  Stream<List<KnownHostEntry>> watchAll() {
    final query = _database.select(_database.knownHosts)
      ..orderBy([(row) => OrderingTerm.desc(row.decidedAt)]);
    return query.watch().map(
      (rows) => rows.map(_toDomain).toList(growable: false),
    );
  }

  @override
  Future<HostVerificationDecision> evaluate({
    required String host,
    required int port,
    required String algorithm,
    required String publicKey,
    required String fingerprint,
  }) async {
    try {
      final rows = await (_database.select(
        _database.knownHosts,
      )..where((tbl) => tbl.host.equals(host) & tbl.port.equals(port))).get();
      KnownHost? revoked;
      for (final row in rows) {
        if (row.status == 'revoked' &&
            row.algorithm == algorithm &&
            row.publicKey == publicKey) {
          revoked = row;
          break;
        }
      }
      revoked ??= _firstWhereOrNull(rows, (row) => row.status == 'revoked');
      if (revoked != null) {
        return HostVerificationDecision(
          result: HostVerificationResult.revoked,
          revokedEntry: _toDomain(revoked),
        );
      }

      final trustedMatch = _firstWhereOrNull(rows, (row) {
        return row.status == 'trusted' &&
            row.algorithm == algorithm &&
            row.publicKey == publicKey &&
            row.fingerprint == fingerprint;
      });
      if (trustedMatch != null) {
        return HostVerificationDecision(
          result: HostVerificationResult.trusted,
          currentTrusted: _toDomain(trustedMatch),
        );
      }

      final conflicting = _firstWhereOrNull(rows, (row) {
        return row.status == 'trusted' &&
            (row.algorithm != algorithm ||
                row.publicKey != publicKey ||
                row.fingerprint != fingerprint);
      });
      if (conflicting != null) {
        return HostVerificationDecision(
          result: HostVerificationResult.keyChanged,
          conflictingTrusted: _toDomain(conflicting),
        );
      }

      return const HostVerificationDecision(
        result: HostVerificationResult.unknown,
      );
    } catch (_) {
      return const HostVerificationDecision(
        result: HostVerificationResult.verificationError,
      );
    }
  }

  @override
  Future<void> saveTrusted(KnownHostEntry entry) async {
    await _database
        .into(_database.knownHosts)
        .insertOnConflictUpdate(
          KnownHostsCompanion(
            id: Value(entry.id),
            host: Value(entry.host),
            port: Value(entry.port),
            algorithm: Value(entry.algorithm),
            publicKey: Value(entry.publicKey),
            fingerprint: Value(entry.fingerprint),
            status: const Value('trusted'),
            decidedAt: Value(entry.decidedAt.toUtc().millisecondsSinceEpoch),
          ),
        );
  }

  @override
  Future<void> revoke(KnownHostEntry entry) async {
    await _database
        .into(_database.knownHosts)
        .insertOnConflictUpdate(
          KnownHostsCompanion(
            id: Value(entry.id),
            host: Value(entry.host),
            port: Value(entry.port),
            algorithm: Value(entry.algorithm),
            publicKey: Value(entry.publicKey),
            fingerprint: Value(entry.fingerprint),
            status: const Value('revoked'),
            decidedAt: Value(entry.decidedAt.toUtc().millisecondsSinceEpoch),
          ),
        );
  }

  @override
  Future<void> replaceTrust({
    required KnownHostEntry previous,
    required KnownHostEntry replacement,
  }) async {
    await _database.transaction(() async {
      await revoke(
        KnownHostEntry(
          id: previous.id,
          host: previous.host,
          port: previous.port,
          algorithm: previous.algorithm,
          publicKey: previous.publicKey,
          fingerprint: previous.fingerprint,
          status: HostTrustStatus.revoked,
          decidedAt: DateTime.now().toUtc(),
        ),
      );
      await saveTrusted(replacement);
    });
  }

  KnownHostEntry _toDomain(KnownHost row) {
    return KnownHostEntry(
      id: row.id,
      host: row.host,
      port: row.port,
      algorithm: row.algorithm,
      publicKey: row.publicKey,
      fingerprint: row.fingerprint,
      status: row.status == 'revoked'
          ? HostTrustStatus.revoked
          : HostTrustStatus.trusted,
      decidedAt: DateTime.fromMillisecondsSinceEpoch(
        row.decidedAt,
        isUtc: true,
      ),
    );
  }

  KnownHost? _firstWhereOrNull(
    List<KnownHost> rows,
    bool Function(KnownHost row) predicate,
  ) {
    for (final row in rows) {
      if (predicate(row)) return row;
    }
    return null;
  }
}
