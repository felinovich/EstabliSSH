enum WindowClass { compact, medium, expanded }

class DeviceCapabilities {
  const DeviceCapabilities({required this.width, required this.windowClass});

  final double width;
  final WindowClass windowClass;

  static DeviceCapabilities resolve(double width) {
    final windowClass = width < 600
        ? WindowClass.compact
        : width < 1100
        ? WindowClass.medium
        : WindowClass.expanded;
    return DeviceCapabilities(width: width, windowClass: windowClass);
  }

  bool get isCompact => windowClass == WindowClass.compact;
  bool get isDualPane => windowClass == WindowClass.expanded;
}
