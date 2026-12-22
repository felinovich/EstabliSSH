import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' as material;
import 'package:establissh/core/localization/diagnostics.dart';
import 'package:establissh/core/localization/formatters.dart';

import '../../../../app/providers.dart';
import '../../../../core/ui/adaptive/adaptive_scaffold.dart';
import '../../../../core/ui/adaptive/notice.dart';
import '../../../connections/domain/entities/connection_profile.dart';
import '../../domain/entities/session_prompts.dart';
import '../../domain/entities/ssh_session.dart';
import '../../domain/repositories/ssh_session_manager.dart';

class SessionsPage extends ConsumerWidget {
  const SessionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final platform = ref.watch(appPlatformProvider);
    final sessions = ref.watch(sshSessionsProvider);
    final profiles = ref.watch(profilesProvider);

    return AdaptiveScaffold(
      platform: platform,
      title: context.l10n.navSshSessions,
      child: material.Material(
        color: material.Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: sessions.when(
            data: (sessionItems) {
              return profiles.when(
                data: (profileItems) => _SessionsView(
                  sessions: sessionItems,
                  profiles: profileItems,
                  onConnect: (profile) => _connect(context, ref, profile.id),
                  onReconnect: (session) => _reconnect(context, ref, session),
                  onDisconnect: (session) => ref
                      .read(sshSessionManagerProvider)
                      .disconnect(session.id),
                ),
                error: (error, stackTrace) =>
                    Center(child: Text(context.l10n.errorLoad)),
                loading: () =>
                    const Center(child: material.CircularProgressIndicator()),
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

  Future<void> _connect(
    BuildContext context,
    WidgetRef ref,
    String profileId,
  ) async {
    final manager = ref.read(sshSessionManagerProvider);
    try {
      await manager.connect(
        ConnectSessionInput(
          profileId: profileId,
          passwordPrompt: () => _askSecret(
            context,
            title: (l) => l.securityPassword,
            label: (l) => l.profilePassword,
            obscureText: true,
          ),
          keyPassphrasePrompt: () => _askSecret(
            context,
            title: (l) => l.securityKeyPassphrase,
            label: (l) => l.securityPassphrase,
            obscureText: true,
          ),
          hostVerificationPrompt: (prompt) =>
              _confirmHostVerification(context, prompt),
          keyboardInteractivePrompt: (prompt) =>
              _askInteractiveAnswers(context, prompt),
        ),
      );
    } on Exception {
      if (!context.mounted) return;
      showNotice(context, (l) => l.errorConnect);
    }
  }

  Future<void> _reconnect(
    BuildContext context,
    WidgetRef ref,
    SshSession session,
  ) async {
    final manager = ref.read(sshSessionManagerProvider);
    try {
      await manager.reconnect(
        sessionId: session.id,
        passwordPrompt: () => _askSecret(
          context,
          title: (l) => l.securityPassword,
          label: (l) => l.profilePassword,
          obscureText: true,
        ),
        keyPassphrasePrompt: () => _askSecret(
          context,
          title: (l) => l.securityKeyPassphrase,
          label: (l) => l.securityPassphrase,
          obscureText: true,
        ),
        hostVerificationPrompt: (prompt) =>
            _confirmHostVerification(context, prompt),
        keyboardInteractivePrompt: (prompt) =>
            _askInteractiveAnswers(context, prompt),
      );
    } on Exception {
      if (!context.mounted) return;
      showNotice(context, (l) => l.errorReconnect);
    }
  }

  Future<String?> _askSecret(
    BuildContext context, {
    required LocalizedMessage title,
    required LocalizedMessage label,
    required bool obscureText,
  }) async {
    final controller = TextEditingController();
    return material.showDialog<String>(
      context: context,
      builder: (context) => material.AlertDialog(
        title: Text(title(context.l10n)),
        content: material.TextField(
          controller: controller,
          obscureText: obscureText,
          decoration: material.InputDecoration(labelText: label(context.l10n)),
        ),
        actions: [
          material.TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.l10n.commonCancel),
          ),
          material.FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: Text(context.l10n.securityContinue),
          ),
        ],
      ),
    );
  }

  Future<HostVerificationAction> _confirmHostVerification(
    BuildContext context,
    HostVerificationPrompt prompt,
  ) async {
    final action = await material.showDialog<HostVerificationAction>(
      context: context,
      builder: (context) {
        final title = switch (prompt.reason) {
          HostVerificationReason.unknown => context.l10n.securityUnknownServer,
          HostVerificationReason.keyChanged =>
            context.l10n.securityServerKeyChanged,
          HostVerificationReason.revoked => context.l10n.securityRevokedKey,
        };

        final content = switch (prompt.reason) {
          HostVerificationReason.unknown =>
            '${context.l10n.securityDestination}: ${prompt.host}:${prompt.port}\n${context.l10n.securityAlgorithm}: ${prompt.algorithm}\n${context.l10n.securityFingerprint}: ${prompt.fingerprint}\n\n${context.l10n.securityVerifyFingerprint}',
          HostVerificationReason.keyChanged =>
            '${context.l10n.securityDestination}: ${prompt.host}:${prompt.port}\n${context.l10n.securityPreviousFingerprint}: ${prompt.previousFingerprint ?? context.l10n.securityUnavailable}\n${context.l10n.securityNewFingerprint}: ${prompt.fingerprint}\n\n${context.l10n.securityConfirmRotation}',
          HostVerificationReason.revoked =>
            context.l10n.securityRevokedDestination,
        };

        return material.AlertDialog(
          scrollable: true,
          title: Text(title),
          content: Text(content),
          actions: [
            material.TextButton(
              onPressed: () =>
                  Navigator.of(context).pop(HostVerificationAction.reject),
              child: Text(context.l10n.commonCancel),
            ),
            if (prompt.reason == HostVerificationReason.unknown)
              material.FilledButton(
                onPressed: () =>
                    Navigator.of(context).pop(HostVerificationAction.trust),
                child: Text(context.l10n.securityTrustAndConnect),
              ),
            if (prompt.reason == HostVerificationReason.keyChanged)
              material.FilledButton(
                onPressed: () =>
                    Navigator.of(context)
                        .pop(HostVerificationAction.replaceTrust),
                child: Text(context.l10n.securityReplaceTrust),
              ),
          ],
        );
      },
    );
    return action ?? HostVerificationAction.reject;
  }

  Future<List<String>?> _askInteractiveAnswers(
    BuildContext context,
    KeyboardInteractivePrompt prompt,
  ) async {
    final controllers = prompt.prompts
        .map((_) => TextEditingController())
        .toList(growable: false);
    final answers = await material.showDialog<List<String>>(
      context: context,
      builder: (context) => material.AlertDialog(
        title: Text(
          prompt.title.isEmpty
              ? context.l10n.securityInteractiveAuthentication
              : prompt.title,
        ),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (prompt.instruction.isNotEmpty) Text(prompt.instruction),
                if (prompt.instruction.isNotEmpty) const SizedBox(height: 12),
                for (var index = 0; index < prompt.prompts.length; index++) ...[
                  material.TextField(
                    controller: controllers[index],
                    obscureText: !prompt.prompts[index].echo,
                    decoration: material.InputDecoration(
                      labelText: prompt.prompts[index].text,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ),
        actions: [
          material.TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.l10n.commonCancel),
          ),
          material.FilledButton(
            onPressed: () => Navigator.of(
              context,
            ).pop(controllers.map((item) => item.text).toList(growable: false)),
            child: Text(context.l10n.commonSend),
          ),
        ],
      ),
    );
    return answers;
  }
}

class _SessionsView extends StatelessWidget {
  const _SessionsView({
    required this.sessions,
    required this.profiles,
    required this.onConnect,
    required this.onReconnect,
    required this.onDisconnect,
  });

  final List<SshSession> sessions;
  final List<ConnectionProfile> profiles;
  final Future<void> Function(ConnectionProfile profile) onConnect;
  final Future<void> Function(SshSession session) onReconnect;
  final Future<void> Function(SshSession session) onDisconnect;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  spacing: 8,
                  children: [
                    material.TextButton.icon(
                      onPressed: () => context.go('/files'),
                      icon: const material.Icon(material.Icons.folder_open),
                      label: Text(context.l10n.navFileBrowser),
                    ),
                    material.TextButton.icon(
                      onPressed: () => context.go('/transfers'),
                      icon: const material.Icon(material.Icons.sync_alt),
                      label: Text(context.l10n.navTransfers),
                    ),
                    material.TextButton.icon(
                      onPressed: () => context.go('/terminal'),
                      icon: const material.Icon(material.Icons.terminal),
                      label: Text(context.l10n.navTerminal),
                    ),
                    material.TextButton.icon(
                      onPressed: () => context.go('/editor'),
                      icon: const material.Icon(material.Icons.edit),
                      label: Text(context.l10n.sessionEditor),
                    ),
                  ],
                ),
              ),
              Text(
                '${context.l10n.sessionActiveAndRecentSessions} · ${context.l10n.activeSessions(sessions.where((s) => s.state == SshSessionState.connected).length)}',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
        sessions.isEmpty
            ? SliverToBoxAdapter(
                child: Text(context.l10n.sessionNoSessionsRecorded),
              )
            : SliverList.separated(
                itemCount: sessions.length,
                separatorBuilder: (_, _) => const material.Divider(),
                itemBuilder: (context, index) {
                  final session = sessions[index];
                  return material.ListTile(
                    title: Text(session.profileAlias),
                    subtitle: Text(
                      '${session.username}@${session.host}:${session.port} · ${_stateLabel(context, session.state)}'
                      '${session.errorMessage == null ? '' : '\n${context.l10n.diagnostic(session.errorMessage)}'}',
                    ),
                    isThreeLine: session.errorMessage != null,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (session.state == SshSessionState.connected)
                          material.TextButton(
                            onPressed: () => onDisconnect(session),
                            child: Text(context.l10n.sessionDisconnect),
                          ),
                        if (session.state == SshSessionState.error ||
                            session.state == SshSessionState.disconnected)
                          material.TextButton(
                            onPressed: () => onReconnect(session),
                            child: Text(context.l10n.sessionReconnect),
                          ),
                      ],
                    ),
                  );
                },
              ),
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              Text(
                context.l10n.sessionAvailableProfiles,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
        profiles.isEmpty
            ? SliverToBoxAdapter(
                child: Text(context.l10n.sessionNoConnectionProfilesAvailable),
              )
            : SliverList.separated(
                itemCount: profiles.length,
                separatorBuilder: (_, _) => const material.Divider(height: 1),
                itemBuilder: (context, index) {
                  final profile = profiles[index];
                  return material.ListTile(
                    title: Text(profile.alias),
                    subtitle: Text(
                      '${profile.username}@${profile.host}:${profile.port}',
                    ),
                    trailing: material.FilledButton.tonal(
                      onPressed: () => onConnect(profile),
                      child: Text(context.l10n.sessionConnect),
                    ),
                  );
                },
              ),
      ],
    );
  }

  String _stateLabel(BuildContext context, SshSessionState state) {
    switch (state) {
      case SshSessionState.disconnected:
        return context.l10n.sessionDisconnected;
      case SshSessionState.connecting:
        return context.l10n.sessionConnecting;
      case SshSessionState.verifyingIdentity:
        return context.l10n.sessionVerifyingIdentity;
      case SshSessionState.authenticating:
        return context.l10n.sessionAuthenticating;
      case SshSessionState.connected:
        return context.l10n.sessionConnected;
      case SshSessionState.reconnecting:
        return context.l10n.sessionReconnecting;
      case SshSessionState.closing:
        return context.l10n.sessionClosing;
      case SshSessionState.error:
        return context.l10n.commonError;
    }
  }
}
