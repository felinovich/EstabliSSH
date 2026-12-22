import 'package:cupertino_ui/cupertino_ui.dart' as cupertino;
import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../app/providers.dart';
import '../../../features/sessions/domain/entities/ssh_session.dart';
import '../../localization/formatters.dart';
import '../../platform/app_platform.dart';
import '../branding/establissh_branding.dart';
import 'workspace.dart';

typedef _Destination = ({String path, String label, IconData icon});

class AdaptiveScaffold extends StatelessWidget {
  const AdaptiveScaffold({
    super.key,
    required this.platform,
    required this.title,
    required this.child,
    this.beforeLeave,
  });
  final AppPlatform platform;
  final String title;
  final Widget child;
  final Future<bool> Function()? beforeLeave;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final path = GoRouterState.of(context).uri.path;
    final p = WorkspaceColors.of(context);
    final destinations = <_Destination>[
      (
        path: '/connections',
        label: l.navConnections,
        icon: m.Icons.dns_outlined,
      ),
      (path: '/files', label: l.navFileBrowser, icon: m.Icons.folder_outlined),
      (path: '/terminal', label: l.navTerminal, icon: m.Icons.terminal),
      (path: '/transfers', label: l.navTransfers, icon: m.Icons.swap_vert),
      (path: '/sessions', label: l.navSshSessions, icon: m.Icons.lan_outlined),
      (path: '/editor', label: l.sessionEditor, icon: m.Icons.edit_note),
      (path: '/tunnels', label: l.navTunnels, icon: m.Icons.route_outlined),
      (
        path: '/synchronization',
        label: l.navSynchronization,
        icon: m.Icons.sync,
      ),
      (path: '/keys', label: l.navSshIdentities, icon: m.Icons.key_outlined),
      (
        path: '/known-hosts',
        label: l.navTrustedServers,
        icon: m.Icons.verified_user_outlined,
      ),
      (
        path: '/settings',
        label: l.navSettings,
        icon: m.Icons.settings_outlined,
      ),
    ];
    final current = destinations.firstWhere((d) => d.path == path);
    final pushedSettings = path == '/settings' && context.canPop();
    Future<void> navigate(String to) async {
      if (to == path) return;
      if (pushedSettings) {
        context.pop(to);
        return;
      }
      if (to == '/settings') {
        final destination = await context.push<String>(to);
        if (destination != null && context.mounted) await navigate(destination);
        return;
      }
      if (beforeLeave != null && !await beforeLeave!()) return;
      if (context.mounted) context.go(to);
    }

    final size = MediaQuery.sizeOf(context);
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;

    final wide = size.width >= 960 && scale <= 1.45;
    final short = size.height - MediaQuery.viewInsetsOf(context).bottom < 480;
    final labels = size.width >= 380 * scale && !short;
    final rail = ColoredBox(
      color: WorkspaceColors.rail,
      child: ListView(
        primary: false,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 28),
            child: EstabliSSHLogo(
              variant: EstabliSSHBrandVariant.dark,
              height: 44,
            ),
          ),
          for (final d in destinations) ...[
            if (d.path == '/keys')
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: m.Divider(color: Color(0xff304255)),
              ),
            Semantics(
              selected: d.path == path,
              child: m.TextButton.icon(
                key: ValueKey('nav-${d.path}'),
                style: m.TextButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  minimumSize: const Size(0, 44),
                  foregroundColor: d.path == path
                      ? WorkspaceColors.mint
                      : const Color(0xffd4dfeb),
                  backgroundColor: d.path == path
                      ? const Color(0xff20453f)
                      : null,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () => navigate(d.path),
                icon: Icon(d.icon, size: 18),
                label: Text(d.label),
              ),
            ),
          ],
        ],
      ),
    );
    Widget tab(_Destination d) => Expanded(
      child: Semantics(
        selected: d.path == path,
        child: m.Tooltip(
          message: d.label,
          child: m.TextButton(
            key: ValueKey('nav-${d.path}'),
            style: m.TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(48, 48),
              foregroundColor: path == d.path ? p.accent : p.muted,
              backgroundColor: path == d.path ? p.selection : null,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => navigate(d.path),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(d.icon, semanticLabel: labels ? null : d.label),
                if (labels)
                  Text(
                    d.label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    final more = m.PopupMenuButton<String>(
      tooltip: m.MaterialLocalizations.of(context).moreButtonTooltip,
      icon: Icon(
        m.Icons.more_horiz,
        color: destinations.indexOf(current) >= 4 ? p.accent : p.muted,
      ),
      onSelected: navigate,
      itemBuilder: (_) => [
        for (final d in destinations.skip(4))
          m.PopupMenuItem(
            value: d.path,
            child: Row(
              children: [
                Icon(d.icon),
                const SizedBox(width: 12),
                Expanded(child: Text(d.label)),
              ],
            ),
          ),
      ],
    );
    final body = m.Material(
      type: m.MaterialType.transparency,
      child: SafeArea(
        child: Row(
          children: [
            SizedBox(width: wide ? 232 : 0, child: wide ? rail : null),
            Expanded(
              child: Column(
                children: [
                  if (!short || pushedSettings)
                    Container(
                      height: wide ? 61 : 48,
                      padding: EdgeInsets.symmetric(horizontal: wide ? 28 : 12),
                      decoration: BoxDecoration(
                        color: p.panel,
                        border: Border(bottom: BorderSide(color: p.border)),
                      ),
                      child: Row(
                        children: [
                          if (pushedSettings)
                            m.IconButton(
                              tooltip: l.filesBack,
                              onPressed: () => context.pop(),
                              icon: const Icon(m.Icons.arrow_back),
                            ),
                          if (wide) ...[
                            Icon(current.icon, size: 18, color: p.accent),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text.rich(
                                TextSpan(
                                  text: path == "/files"
                                      ? l.navFiles
                                      : current.label,
                                ),
                                style: TextStyle(color: p.muted, fontSize: 13),
                              ),
                            ),
                          ] else ...[
                            const EstabliSSHSymbol(size: 30),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                ProductIdentity.name,
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                          if (path != '/settings')
                            m.IconButton(
                              tooltip: l.navSettings,
                              onPressed: () => navigate('/settings'),
                              icon: const Icon(
                                m.Icons.settings_outlined,
                                size: 20,
                              ),
                            ),
                        ],
                      ),
                    ),
                  Expanded(
                    key: const ValueKey('workspace-content'),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        wide ? 28 : 12,
                        short ? 4 : 16,
                        wide ? 28 : 12,
                        12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!short)
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxHeight: size.height * .23,
                              ),
                              child: SingleChildScrollView(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Semantics(
                                    header: true,
                                    child: Text(
                                      title,
                                      key: const ValueKey('workspace-title'),
                                      style: TextStyle(
                                        color: p.ink,
                                        fontSize: wide ? 33 : 25,
                                        height: 1.13,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -.6,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          Expanded(
                            key: const ValueKey("workspace-page"),
                            child: path == '/files'
                                ? child
                                : WorkspacePanel(child: child),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (wide && !short)
                    Container(
                      height: 32,
                      color: p.panel,
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Row(
                        children: [
                          Expanded(
                            child: Consumer(
                              builder: (context, ref, _) {
                                final count = ref.watch(
                                  sshSessionsProvider.select(
                                    (value) => value.asData?.value
                                        .where(
                                          (session) =>
                                              session.state ==
                                              SshSessionState.connected,
                                        )
                                        .length,
                                  ),
                                );
                                return Text(
                                  count == null
                                      ? l.navSshSessions
                                      : l.activeSessions(count),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: p.muted,
                                  ),
                                );
                              },
                            ),
                          ),

                          Text(
                            ProductIdentity.name,
                            style: TextStyle(fontSize: 12, color: p.muted),
                          ),
                        ],
                      ),
                    ),
                  if (!wide)
                    ColoredBox(
                      color: p.panel,
                      child: Row(
                        children: [
                          for (final d in destinations.take(4)) tab(d),
                          more,
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return switch (platform) {
      AppPlatform.windows => fluent.ScaffoldPage(
        padding: EdgeInsets.zero,
        content: body,
      ),
      AppPlatform.ios || AppPlatform.macos => cupertino.CupertinoPageScaffold(
        backgroundColor: p.base,
        child: body,
      ),
      AppPlatform.android || AppPlatform.linux => m.Scaffold(body: body),
    };
  }
}
