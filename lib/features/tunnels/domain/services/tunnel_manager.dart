import '../entities/tunnel_capabilities.dart';
import '../entities/tunnel_configuration.dart';
import '../entities/tunnel_session.dart';

abstract interface class TunnelManager {
  Stream<List<TunnelConfiguration>> watchConfigurations();
  Stream<List<TunnelSession>> watchTunnelSessions();
  TunnelCapabilities capabilities();

  Future<TunnelConfiguration> saveConfiguration(TunnelConfiguration input);
  Future<void> deleteConfiguration(String configurationId);

  Future<TunnelSession> startTunnel({
    required String configurationId,
    required String sessionId,
  });

  Future<void> stopTunnel(String configurationId);
  Future<void> stopTunnelsForSession(String sessionId);
  TunnelSession? getTunnelSession(String configurationId);
  Future<void> dispose();
}
