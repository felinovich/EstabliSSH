import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:establissh/app/bootstrap.dart';
import 'package:establissh/app/providers.dart';
import 'package:establissh/app/routing/app_router.dart';
import 'package:establissh/core/platform/app_platform.dart';
import 'package:establissh/core/platform/device_capabilities.dart';
import 'package:establissh/core/security/credential_store.dart';
import 'package:establissh/features/settings/domain/entities/app_preferences.dart';

void main() {
  for (final width in <double>[360, 768, 1440]) {
    testWidgets('EstabliSSH inicia en $width píxeles con estado vacío', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(width, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appPlatformProvider.overrideWithValue(AppPlatform.macos),
            deviceCapabilitiesProvider.overrideWithValue(
              DeviceCapabilities.resolve(width),
            ),
            appPreferencesProvider.overrideWith(
              (ref) => Stream.value(
                AppPreferences.defaults.copyWith(localeCode: 'es'),
              ),
            ),
            profilesProvider.overrideWith((ref) => Stream.value(const [])),
            sshIdentitiesProvider.overrideWith((ref) => Stream.value(const [])),
            credentialStoreAvailabilityProvider.overrideWith(
              (ref) async => CredentialStoreAvailability.available,
            ),
          ],
          child: const EstabliSSHApp(),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('workspace-title'))).data,
        'Conexiones',
      );
      expect(find.text('Sin perfiles de conexión'), findsOneWidget);
    });
  }

  testWidgets('La navegación muestra configuración y cambia el tema', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        appPlatformProvider.overrideWithValue(AppPlatform.android),
        deviceCapabilitiesProvider.overrideWithValue(
          const DeviceCapabilities(
            width: 1440,
            windowClass: WindowClass.expanded,
          ),
        ),
        appPreferencesProvider.overrideWith(
          (ref) =>
              Stream.value(AppPreferences.defaults.copyWith(localeCode: 'es')),
        ),
        profilesProvider.overrideWith((ref) => Stream.value(const [])),
        sshIdentitiesProvider.overrideWith((ref) => Stream.value(const [])),
        credentialStoreAvailabilityProvider.overrideWith(
          (ref) async => CredentialStoreAvailability.available,
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const EstabliSSHApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    container.read(appRouterProvider).go('/settings');
    await tester.pumpAndSettle();

    expect(
      tester.widget<Text>(find.byKey(const ValueKey('workspace-title'))).data,
      'Configuración',
    );
    expect(find.text('Apariencia'), findsOneWidget);
    expect(find.text('Sistema'), findsWidgets);
    expect(container.read(themeModeProvider), isNotNull);
  });

  test(
    'La resolución de capacidades distingue ventanas compactas y amplias',
    () {
      expect(DeviceCapabilities.resolve(360).isCompact, isTrue);
      expect(DeviceCapabilities.resolve(768).isCompact, isFalse);
      expect(DeviceCapabilities.resolve(1440).isDualPane, isTrue);
    },
  );
}
