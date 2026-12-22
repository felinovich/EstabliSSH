import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart' hide TunnelConfiguration;
import '../core/filesystem/file_bookmark.dart';
import '../core/platform/app_platform.dart';
import '../core/platform/device_capabilities.dart';
import '../core/security/credential_store.dart';
import '../core/security/flutter_secure_credential_store.dart';
import '../core/security/secret_reference_factory.dart';
import '../core/theme/app_theme_mode.dart';
import '../features/connections/application/services/connection_profile_service.dart';
import '../features/connections/data/repositories/drift_connection_profiles_repository.dart';
import '../features/connections/domain/entities/connection_profile.dart';
import '../features/connections/domain/repositories/connection_profiles_repository.dart';
import '../features/known_hosts/application/services/known_hosts_service.dart';
import '../features/known_hosts/data/repositories/drift_known_hosts_repository.dart';
import '../features/known_hosts/domain/entities/known_host_entry.dart';
import '../features/known_hosts/domain/repositories/known_hosts_repository.dart';
import '../features/local_files/data/adapters/dart_io_local_file_system.dart';
import '../features/local_files/data/repositories/drift_file_bookmarks_repository.dart';
import '../features/local_files/domain/repositories/file_bookmarks_repository.dart';
import '../features/local_files/domain/repositories/local_file_system.dart';
import '../features/remote_files/data/adapters/sftp_remote_file_system.dart';
import '../features/remote_files/domain/repositories/remote_file_system.dart';
import '../features/settings/data/repositories/drift_preferences_repository.dart';
import '../features/settings/domain/entities/app_preferences.dart';
import '../features/settings/domain/repositories/preferences_repository.dart';
import '../features/sessions/data/adapters/dart_ssh_connection_factory.dart';
import '../features/sessions/data/adapters/dart_ssh_session_manager.dart';
import '../features/sessions/domain/entities/ssh_session.dart';
import '../features/sessions/domain/repositories/ssh_session_manager.dart';
import '../features/sessions/domain/services/ssh_connection_factory.dart';
import '../features/ssh_keys/application/services/ssh_identity_service.dart';
import '../features/ssh_keys/data/repositories/drift_ssh_identity_repository.dart';
import '../features/ssh_keys/domain/entities/ssh_identity.dart';
import '../features/ssh_keys/domain/repositories/ssh_identity_repository.dart';
import '../features/transfers/application/services/transfer_queue_manager.dart';
import '../features/transfers/data/repositories/drift_transfer_tasks_repository.dart';
import '../features/transfers/domain/entities/transfer_task.dart';
import '../features/transfers/domain/repositories/transfer_tasks_repository.dart';
import '../features/tunnels/application/services/tunnel_service.dart';
import '../features/tunnels/data/repositories/drift_tunnel_configurations_repository.dart';
import '../features/tunnels/domain/entities/tunnel_configuration.dart';
import '../features/tunnels/domain/entities/tunnel_session.dart';
import '../features/tunnels/domain/repositories/tunnel_configurations_repository.dart';
import '../features/tunnels/domain/services/tunnel_manager.dart';
import '../features/synchronization/application/services/sync_service.dart';

final platformDetectorProvider = Provider<PlatformDetector>(
  (ref) => const DevicePlatformDetector(),
);

final appPlatformProvider = Provider<AppPlatform>(
  (ref) => ref.watch(platformDetectorProvider).detect(),
);

final deviceCapabilitiesProvider = Provider<DeviceCapabilities>(
  (ref) =>
      const DeviceCapabilities(width: 1440, windowClass: WindowClass.expanded),
);

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});

final credentialStoreProvider = Provider<CredentialStore>(
  (ref) => FlutterSecureCredentialStore(),
);

final credentialStoreAvailabilityProvider =
    FutureProvider<CredentialStoreAvailability>(
      (ref) => ref.watch(credentialStoreProvider).availability(),
    );

final secretReferenceFactoryProvider = Provider<SecretReferenceFactory>(
  (ref) => const SecretReferenceFactory(),
);

final connectionProfilesRepositoryProvider =
    Provider<ConnectionProfilesRepository>(
      (ref) =>
          DriftConnectionProfilesRepository(ref.watch(appDatabaseProvider)),
    );

final sshIdentityRepositoryProvider = Provider<SshIdentityRepository>(
  (ref) => DriftSshIdentityRepository(ref.watch(appDatabaseProvider)),
);

final knownHostsRepositoryProvider = Provider<KnownHostsRepository>(
  (ref) => DriftKnownHostsRepository(ref.watch(appDatabaseProvider)),
);

final localFileSystemProvider = Provider<LocalFileSystem>(
  (ref) => const DartIoLocalFileSystem(),
);

final fileBookmarksRepositoryProvider = Provider<FileBookmarksRepository>(
  (ref) => DriftFileBookmarksRepository(ref.watch(appDatabaseProvider)),
);

final fileBookmarksProvider = StreamProvider<List<FileBookmark>>((ref) {
  return ref.watch(fileBookmarksRepositoryProvider).watchAll();
});

final preferencesRepositoryProvider = Provider<PreferencesRepository>(
  (ref) => DriftPreferencesRepository(ref.watch(appDatabaseProvider)),
);

final connectionProfileServiceProvider = Provider<ConnectionProfileService>(
  (ref) => ConnectionProfileService(
    ref.watch(connectionProfilesRepositoryProvider),
    ref.watch(appDatabaseProvider),
    ref.watch(credentialStoreProvider),
    ref.watch(secretReferenceFactoryProvider),
  ),
);

final sshIdentityServiceProvider = Provider<SshIdentityService>(
  (ref) => SshIdentityService(
    ref.watch(sshIdentityRepositoryProvider),
    ref.watch(connectionProfilesRepositoryProvider),
    ref.watch(appDatabaseProvider),
    ref.watch(credentialStoreProvider),
    ref.watch(secretReferenceFactoryProvider),
  ),
);

final knownHostsServiceProvider = Provider<KnownHostsService>(
  (ref) => KnownHostsService(ref.watch(knownHostsRepositoryProvider)),
);

final sshConnectionFactoryProvider = Provider<SshConnectionFactory>(
  (ref) => const DartSshConnectionFactory(),
);

final sshSessionManagerProvider = Provider<SshSessionManager>((ref) {
  final manager = DartSshSessionManager(
    ref.watch(connectionProfilesRepositoryProvider),
    ref.watch(sshIdentityRepositoryProvider),
    ref.watch(knownHostsRepositoryProvider),
    ref.watch(knownHostsServiceProvider),
    ref.watch(credentialStoreProvider),
    ref.watch(sshConnectionFactoryProvider),
  );
  ref.onDispose(manager.dispose);
  return manager;
});

final remoteFileSystemProvider = Provider<RemoteFileSystem>(
  (ref) => SftpRemoteFileSystem(ref.watch(sshSessionManagerProvider)),
);

final transferTasksRepositoryProvider = Provider<TransferTasksRepository>(
  (ref) => DriftTransferTasksRepository(ref.watch(appDatabaseProvider)),
);

final transferQueueManagerProvider = Provider<TransferQueueManager>(
  (ref) => TransferQueueManager(
    ref.watch(transferTasksRepositoryProvider),
    ref.watch(sshSessionManagerProvider),
  ),
);

final tunnelConfigurationsRepositoryProvider =
    Provider<TunnelConfigurationsRepository>(
      (ref) =>
          DriftTunnelConfigurationsRepository(ref.watch(appDatabaseProvider)),
    );

final tunnelManagerProvider = Provider<TunnelManager>((ref) {
  final manager = TunnelService(
    ref.watch(tunnelConfigurationsRepositoryProvider),
    ref.watch(sshSessionManagerProvider),
  );
  ref.onDispose(() {
    manager.dispose();
  });
  return manager;
});

final tunnelConfigurationsProvider = StreamProvider<List<TunnelConfiguration>>((
  ref,
) {
  return ref.watch(tunnelManagerProvider).watchConfigurations();
});

final tunnelSessionsProvider = StreamProvider<List<TunnelSession>>((ref) {
  return ref.watch(tunnelManagerProvider).watchTunnelSessions();
});

final syncServiceProvider = Provider<SyncService>(
  (ref) => SyncService(
    ref.watch(localFileSystemProvider),
    ref.watch(remoteFileSystemProvider),
    ref.watch(sshSessionManagerProvider),
    ref.watch(transferQueueManagerProvider),
  ),
);

final transferTasksProvider = StreamProvider<List<TransferTask>>((ref) {
  return ref.watch(transferQueueManagerProvider).watchTasks();
});

final sshSessionsProvider = StreamProvider<List<SshSession>>((ref) {
  return ref.watch(sshSessionManagerProvider).watchSessions();
});

class ProfileSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void update(String value) => state = value;
}

final profileSearchQueryProvider =
    NotifierProvider<ProfileSearchQueryNotifier, String>(
      ProfileSearchQueryNotifier.new,
    );

final profilesProvider = StreamProvider<List<ConnectionProfile>>((ref) {
  final query = ref.watch(profileSearchQueryProvider);
  return ref
      .watch(connectionProfilesRepositoryProvider)
      .watchProfiles(searchTerm: query);
});

final sshIdentitiesProvider = StreamProvider<List<SshIdentity>>((ref) {
  return ref.watch(sshIdentityRepositoryProvider).watchAll();
});

final knownHostsProvider = StreamProvider<List<KnownHostEntry>>((ref) {
  return ref.watch(knownHostsRepositoryProvider).watchAll();
});

final appPreferencesProvider = StreamProvider<AppPreferences>((ref) {
  return ref.watch(preferencesRepositoryProvider).watch();
});

final themeModeProvider = Provider<AppThemeMode>((ref) {
  return ref.watch(appPreferencesProvider).asData?.value.themeMode ??
      AppThemeMode.system;
});

final localeCodeProvider = Provider<String>((ref) {
  return ref.watch(appPreferencesProvider).asData?.value.localeCode ?? 'system';
});

class AppMetadata {
  const AppMetadata({required this.version, required this.buildNumber});

  final String version;
  final String buildNumber;

  String get fullVersion => '$version+$buildNumber';
}

final appMetadataProvider = Provider<AppMetadata>((ref) {
  const version = String.fromEnvironment(
    'FLUTTER_BUILD_NAME',
    defaultValue: '1.0.0',
  );
  const buildNumber = String.fromEnvironment(
    'FLUTTER_BUILD_NUMBER',
    defaultValue: '1',
  );
  return const AppMetadata(version: version, buildNumber: buildNumber);
});
