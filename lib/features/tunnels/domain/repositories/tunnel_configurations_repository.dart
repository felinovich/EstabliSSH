import '../entities/tunnel_configuration.dart';

abstract interface class TunnelConfigurationsRepository {
  Stream<List<TunnelConfiguration>> watchAll();
  Future<TunnelConfiguration?> getById(String id);
  Future<void> save(TunnelConfiguration configuration);
  Future<void> deleteById(String id);
}
