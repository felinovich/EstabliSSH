import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/tunnel_configuration.dart' as domain;
import '../../domain/entities/tunnel_type.dart';
import '../../domain/repositories/tunnel_configurations_repository.dart';

class DriftTunnelConfigurationsRepository
    implements TunnelConfigurationsRepository {
  DriftTunnelConfigurationsRepository(this._database);

  final AppDatabase _database;

  @override
  Stream<List<domain.TunnelConfiguration>> watchAll() {
    final query = _database.select(_database.tunnelConfigurations)
      ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]);
    return query.watch().map(
      (rows) => rows.map(_toDomain).toList(growable: false),
    );
  }

  @override
  Future<domain.TunnelConfiguration?> getById(String id) async {
    final row = await (_database.select(
      _database.tunnelConfigurations,
    )..where((tbl) => tbl.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<void> save(domain.TunnelConfiguration configuration) async {
    await _database
        .into(_database.tunnelConfigurations)
        .insertOnConflictUpdate(
          TunnelConfigurationsCompanion(
            id: Value(configuration.id),
            name: Value(configuration.name),
            profileId: Value(configuration.profileId),
            type: Value(configuration.type.name),
            listenAddress: Value(configuration.listenAddress),
            listenPort: Value(configuration.listenPort),
            destinationAddress: Value(configuration.destinationAddress),
            destinationPort: Value(configuration.destinationPort),
            allowExternal: Value(configuration.allowExternalExposure ? 1 : 0),
            lastError: Value(configuration.lastError),
            createdAt: Value(configuration.createdAt.millisecondsSinceEpoch),
            updatedAt: Value(configuration.updatedAt.millisecondsSinceEpoch),
          ),
        );
  }

  @override
  Future<void> deleteById(String id) async {
    await (_database.delete(
      _database.tunnelConfigurations,
    )..where((tbl) => tbl.id.equals(id))).go();
  }

  domain.TunnelConfiguration _toDomain(TunnelConfiguration row) {
    return domain.TunnelConfiguration(
      id: row.id,
      name: row.name,
      profileId: row.profileId,
      type: TunnelType.values.firstWhere(
        (value) => value.name == row.type,
        orElse: () => TunnelType.local,
      ),
      listenAddress: row.listenAddress,
      listenPort: row.listenPort,
      destinationAddress: row.destinationAddress,
      destinationPort: row.destinationPort,
      allowExternalExposure: row.allowExternal == 1,
      lastError: row.lastError,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row.createdAt,
        isUtc: true,
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        row.updatedAt,
        isUtc: true,
      ),
    );
  }
}
