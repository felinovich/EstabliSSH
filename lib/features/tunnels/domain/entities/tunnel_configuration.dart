import 'tunnel_type.dart';

class TunnelConfiguration {
  const TunnelConfiguration({
    required this.id,
    required this.name,
    required this.profileId,
    required this.type,
    required this.listenAddress,
    required this.listenPort,
    required this.destinationAddress,
    required this.destinationPort,
    required this.allowExternalExposure,
    required this.createdAt,
    required this.updatedAt,
    this.lastError,
  });

  final String id;
  final String name;
  final String profileId;
  final TunnelType type;
  final String listenAddress;
  final int listenPort;
  final String? destinationAddress;
  final int? destinationPort;
  final bool allowExternalExposure;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? lastError;

  TunnelConfiguration copyWith({
    String? name,
    String? profileId,
    TunnelType? type,
    String? listenAddress,
    int? listenPort,
    String? destinationAddress,
    int? destinationPort,
    bool? allowExternalExposure,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? lastError,
    bool clearError = false,
  }) {
    return TunnelConfiguration(
      id: id,
      name: name ?? this.name,
      profileId: profileId ?? this.profileId,
      type: type ?? this.type,
      listenAddress: listenAddress ?? this.listenAddress,
      listenPort: listenPort ?? this.listenPort,
      destinationAddress: destinationAddress ?? this.destinationAddress,
      destinationPort: destinationPort ?? this.destinationPort,
      allowExternalExposure:
          allowExternalExposure ?? this.allowExternalExposure,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}
