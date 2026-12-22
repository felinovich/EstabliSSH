import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' as material;
import 'package:establissh/core/localization/formatters.dart';

import '../../../../app/providers.dart';
import '../../../../core/ui/adaptive/adaptive_scaffold.dart';
import '../../../../core/ui/adaptive/workspace.dart';
import '../../domain/entities/known_host_entry.dart';

class KnownHostsPage extends ConsumerWidget {
  const KnownHostsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final platform = ref.watch(appPlatformProvider);
    final knownHosts = ref.watch(knownHostsProvider);

    return AdaptiveScaffold(
      platform: platform,
      title: context.l10n.navTrustedServers,
      child: material.Material(
        color: material.Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: knownHosts.when(
            data: (items) {
              if (items.isEmpty) {
                return WorkspaceEmpty(
                  material.Icons.verified_user_outlined,
                  context.l10n.trustEmpty,
                );
              }
              return material.ListView.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) => const material.Divider(),
                itemBuilder: (context, index) {
                  final host = items[index];
                  return WorkspaceRow(
                    icon: material.Icons.verified_user_outlined,
                    title: Text('${host.host}:${host.port}'),
                    subtitle: Text(
                      '${host.algorithm} · ${host.fingerprint}\n${host.status == HostTrustStatus.trusted ? context.l10n.securityTrusted : context.l10n.securityRevoked}',
                    ),
                    trailing: host.status == HostTrustStatus.revoked
                        ? null
                        : material.TextButton(
                            onPressed: () async {
                              await ref
                                  .read(knownHostsServiceProvider)
                                  .revoke(host);
                            },
                            child: Text(context.l10n.trustRevoke),
                          ),
                  );
                },
              );
            },
            error: (error, stackTrace) =>
                Center(child: Text(context.l10n.errorLoad)),
            loading: () =>
                const Center(child: material.CircularProgressIndicator()),
          ),
        ),
      ),
    );
  }
}
