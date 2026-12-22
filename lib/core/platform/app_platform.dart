import 'dart:io';

enum AppPlatform { windows, linux, macos, ios, android }

abstract interface class PlatformDetector {
  AppPlatform detect();
}

class DevicePlatformDetector implements PlatformDetector {
  const DevicePlatformDetector();

  @override
  AppPlatform detect() {
    if (Platform.isWindows) return AppPlatform.windows;
    if (Platform.isLinux) return AppPlatform.linux;
    if (Platform.isMacOS) return AppPlatform.macos;
    if (Platform.isIOS) return AppPlatform.ios;
    if (Platform.isAndroid) return AppPlatform.android;
    throw UnsupportedError('Sistema operativo no admitido');
  }
}
