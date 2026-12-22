import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/connections/presentation/pages/connections_page.dart';
import '../../features/editor/presentation/pages/remote_editor_page.dart';
import '../../features/known_hosts/presentation/pages/known_hosts_page.dart';
import '../../features/local_files/presentation/pages/files_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/sessions/presentation/pages/sessions_page.dart';
import '../../features/ssh_keys/presentation/pages/ssh_identities_page.dart';
import '../../features/terminal/presentation/pages/terminal_page.dart';
import '../../features/transfers/presentation/pages/transfers_page.dart';
import '../../features/tunnels/presentation/pages/tunnels_page.dart';
import '../../features/synchronization/presentation/pages/synchronization_page.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/connections',
    routes: [
      GoRoute(
        path: '/connections',
        name: 'connections',
        builder: (context, state) => const ConnectionsPage(),
      ),
      GoRoute(
        path: '/settings',
        name: 'settings',
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: '/keys',
        name: 'keys',
        builder: (context, state) => const SshIdentitiesPage(),
      ),
      GoRoute(
        path: '/known-hosts',
        name: 'known-hosts',
        builder: (context, state) => const KnownHostsPage(),
      ),
      GoRoute(
        path: '/sessions',
        name: 'sessions',
        builder: (context, state) => const SessionsPage(),
      ),
      GoRoute(
        path: '/files',
        name: 'files',
        builder: (context, state) => const FilesPage(),
      ),
      GoRoute(
        path: '/transfers',
        name: 'transfers',
        builder: (context, state) => const TransfersPage(),
      ),
      GoRoute(
        path: '/terminal',
        name: 'terminal',
        builder: (context, state) => const TerminalPage(),
      ),
      GoRoute(
        path: '/editor',
        name: 'editor',
        builder: (context, state) => const RemoteEditorPage(),
      ),
      GoRoute(
        path: '/tunnels',
        name: 'tunnels',
        builder: (context, state) => const TunnelsPage(),
      ),
      GoRoute(
        path: '/synchronization',
        name: 'synchronization',
        builder: (context, state) => const SynchronizationPage(),
      ),
    ],
  );
});
