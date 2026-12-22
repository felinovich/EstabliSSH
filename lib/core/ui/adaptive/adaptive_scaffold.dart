import 'package:establissh/core/localization/formatters.dart';
import 'package:cupertino_ui/cupertino_ui.dart' as cupertino;
import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' as material;

import '../../platform/app_platform.dart';

class AdaptiveScaffold extends StatelessWidget {
  const AdaptiveScaffold({
    super.key,
    required this.platform,
    required this.title,
    required this.child,
  });

  final AppPlatform platform;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final settings = GoRouterState.of(context).uri.path == '/settings';
    void openSettings() {
      if (!settings) context.push('/settings');
    }

    switch (platform) {
      case AppPlatform.windows:
        return fluent.ScaffoldPage(
          header: fluent.PageHeader(
            leading: settings && context.canPop()
                ? fluent.IconButton(
                    icon: Icon(
                      fluent.FluentIcons.back,
                      semanticLabel: context.l10n.filesBack,
                    ),
                    onPressed: () => context.pop(),
                  )
                : null,
            title: Text(title),
            commandBar: settings
                ? null
                : fluent.IconButton(
                    icon: Icon(
                      fluent.FluentIcons.settings,
                      semanticLabel: context.l10n.navSettings,
                    ),
                    onPressed: openSettings,
                  ),
          ),
          content: child,
        );
      case AppPlatform.linux:
      case AppPlatform.android:
        return material.Scaffold(
          appBar: material.AppBar(
            title: Text(title),
            actions: [
              if (!settings)
                material.IconButton(
                  tooltip: context.l10n.navSettings,
                  icon: const Icon(material.Icons.settings),
                  onPressed: openSettings,
                ),
            ],
          ),
          drawer: settings || _wideEnough(context)
              ? null
              : material.Drawer(
                  child: material.SafeArea(
                    child: material.ListView(
                      children: [
                        material.ListTile(
                          leading: const material.Icon(material.Icons.lan),
                          title: Text(context.l10n.navConnections),
                          onTap: () => context.go('/connections'),
                        ),
                        material.ListTile(
                          leading: const material.Icon(material.Icons.settings),
                          title: Text(context.l10n.navSettings),
                          onTap: () {
                            Navigator.pop(context);
                            openSettings();
                          },
                        ),
                        material.ListTile(
                          leading: const material.Icon(material.Icons.vpn_key),
                          title: Text(context.l10n.navSshIdentities),
                          onTap: () => context.go('/keys'),
                        ),
                        material.ListTile(
                          leading: const material.Icon(
                            material.Icons.verified_user,
                          ),
                          title: Text(context.l10n.navTrustedServers),
                          onTap: () => context.go('/known-hosts'),
                        ),
                        material.ListTile(
                          leading: const material.Icon(material.Icons.computer),
                          title: Text(context.l10n.navSshSessions),
                          onTap: () => context.go('/sessions'),
                        ),
                        material.ListTile(
                          leading: const material.Icon(material.Icons.folder),
                          title: Text(context.l10n.navFileBrowser),
                          onTap: () => context.go('/files'),
                        ),
                        material.ListTile(
                          leading: const material.Icon(material.Icons.sync_alt),
                          title: Text(context.l10n.navTransfers),
                          onTap: () => context.go('/transfers'),
                        ),
                        material.ListTile(
                          leading: const material.Icon(material.Icons.terminal),
                          title: Text(context.l10n.navTerminal),
                          onTap: () => context.go('/terminal'),
                        ),
                        material.ListTile(
                          leading: const material.Icon(material.Icons.edit),
                          title: Text(context.l10n.navRemoteEditor),
                          onTap: () => context.go('/editor'),
                        ),
                        material.ListTile(
                          leading: const material.Icon(material.Icons.tune),
                          title: Text(context.l10n.navTunnels),
                          onTap: () => context.go('/tunnels'),
                        ),
                        material.ListTile(
                          leading: const material.Icon(material.Icons.sync),
                          title: Text(context.l10n.navSynchronization),
                          onTap: () => context.go('/synchronization'),
                        ),
                      ],
                    ),
                  ),
                ),
          body: child,
        );
      case AppPlatform.macos:
      case AppPlatform.ios:
        return cupertino.CupertinoPageScaffold(
          navigationBar: cupertino.CupertinoNavigationBar(
            middle: Text(title),
            trailing: settings
                ? null
                : cupertino.CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: openSettings,
                    child: cupertino.Icon(
                      cupertino.CupertinoIcons.settings,
                      semanticLabel: context.l10n.navSettings,
                    ),
                  ),
          ),
          child: SafeArea(child: child),
        );
    }
  }

  bool _wideEnough(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 600;
}
