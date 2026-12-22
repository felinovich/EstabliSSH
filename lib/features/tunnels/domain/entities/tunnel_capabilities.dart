class TunnelCapabilities {
  const TunnelCapabilities({
    required this.supportsLocal,
    required this.supportsRemote,
    required this.supportsDynamic,
    required this.supportsJumpHost,
  });

  final bool supportsLocal;
  final bool supportsRemote;
  final bool supportsDynamic;
  final bool supportsJumpHost;
}
