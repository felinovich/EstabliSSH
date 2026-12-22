import 'tunnel_configuration.dart';
import 'tunnel_state.dart';

class TunnelSession {
  const TunnelSession({
    required this.configuration,
    required this.sessionId,
    required this.state,
    required this.effectiveListenAddress,
    required this.effectiveListenPort,
    required this.updatedAt,
    this.startedAt,
    this.lastError,
  });

  final TunnelConfiguration configuration;
  final String sessionId;
  final TunnelState state;
  final String effectiveListenAddress;
  final int effectiveListenPort;
  final DateTime? startedAt;
  final DateTime updatedAt;
  final String? lastError;

  TunnelSession copyWith({
    TunnelState? state,
    String? effectiveListenAddress,
    int? effectiveListenPort,
    DateTime? startedAt,
    DateTime? updatedAt,
    String? lastError,
    bool clearError = false,
  }) {
    return TunnelSession(
      configuration: configuration,
      sessionId: sessionId,
      state: state ?? this.state,
      effectiveListenAddress:
          effectiveListenAddress ?? this.effectiveListenAddress,
      effectiveListenPort: effectiveListenPort ?? this.effectiveListenPort,
      startedAt: startedAt ?? this.startedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}
