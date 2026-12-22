import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' as material;
import 'package:establissh/core/localization/diagnostics.dart';
import 'package:establissh/core/localization/formatters.dart';

import '../../../../app/providers.dart';
import '../../../../core/ui/adaptive/adaptive_scaffold.dart';
import '../../../../core/ui/branding/establissh_branding.dart';
import '../../../connections/application/services/connection_profile_service.dart';
import '../../../connections/domain/entities/connection_profile.dart';
import '../../../ssh_keys/domain/entities/ssh_identity.dart';

class ConnectionsPage extends ConsumerWidget {
  const ConnectionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final platform = ref.watch(appPlatformProvider);
    final profiles = ref.watch(profilesProvider);
    ref.watch(sshIdentitiesProvider.future);

    return AdaptiveScaffold(
      platform: platform,
      title: context.l10n.navConnections,
      child: material.Material(
        color: material.Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      children: [
                        material.TextField(
                          onChanged: (value) => ref
                              .read(profileSearchQueryProvider.notifier)
                              .update(value),
                          decoration: material.InputDecoration(
                            labelText: context.l10n.connectionSearchProfiles,
                            hintText: context.l10n.connectionAliasServerOrUser,
                          ),
                        ),
                        const SizedBox(height: 8),
                        material.FilledButton.icon(
                          onPressed: () => _openProfileDialog(context, ref),
                          icon: const material.Icon(material.Icons.add),
                          label: Text(context.l10n.connectionNewProfile),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        material.TextButton(
                          onPressed: () => context.go('/sessions'),
                          child: Text(context.l10n.navSshSessions),
                        ),
                        material.TextButton(
                          onPressed: () => context.go('/files'),
                          child: Text(context.l10n.navFiles),
                        ),
                        material.TextButton(
                          onPressed: () => context.go('/keys'),
                          child: Text(context.l10n.navSshIdentities),
                        ),
                        material.TextButton(
                          onPressed: () => context.go('/known-hosts'),
                          child: Text(context.l10n.navTrustedServers),
                        ),
                        material.TextButton(
                          onPressed: () => context.go('/tunnels'),
                          child: Text(context.l10n.navSshTunnels),
                        ),
                        material.TextButton(
                          onPressed: () => context.go('/synchronization'),
                          child: Text(context.l10n.navSynchronization),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
              SliverFillRemaining(
                child: profiles.when(
                  data: (items) {
                    if (items.isEmpty) {
                      return Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const EstabliSSHSymbol(size: 64),
                              const SizedBox(height: 12),
                              Text(
                                context.l10n.connectionNoConnectionProfiles,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    return material.ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const material.Divider(),
                      itemBuilder: (context, index) {
                        final profile = items[index];
                        return material.ListTile(
                          title: Text(profile.alias),
                          subtitle: Text(
                            '${profile.username}@${profile.host}:${profile.port} · ${_authLabel(context, profile.authenticationKind)}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              material.IconButton(
                                tooltip: context.l10n.commonEdit,
                                onPressed: () => _openProfileDialog(
                                  context,
                                  ref,
                                  profile: profile,
                                ),
                                icon: const material.Icon(material.Icons.edit),
                              ),
                              material.IconButton(
                                tooltip: context.l10n.commonDelete,
                                onPressed: () =>
                                    _confirmDelete(context, ref, profile),
                                icon: const material.Icon(
                                  material.Icons.delete,
                                ),
                              ),
                            ],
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
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openProfileDialog(
    BuildContext context,
    WidgetRef ref, {
    ConnectionProfile? profile,
  }) async {
    final identities = await ref.read(sshIdentitiesProvider.future);
    if (!context.mounted) return;
    await material.showDialog<void>(
      context: context,
      builder: (context) => _ProfileDialog(
        existing: profile,
        identities: identities,
        onSubmit: (input) async {
          await ref.read(connectionProfileServiceProvider).save(input);
        },
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    ConnectionProfile profile,
  ) async {
    final shouldDelete = await material.showDialog<bool>(
      context: context,
      builder: (context) => material.AlertDialog(
        title: Text(context.l10n.connectionDeleteProfile),
        content: Text(
          '${context.l10n.deleteNamed(profile.alias)} ${context.l10n.profileKeepIdentities}',
        ),
        actions: [
          material.TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.commonCancel),
          ),
          material.FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.commonDelete),
          ),
        ],
      ),
    );

    if (shouldDelete == true) {
      await ref.read(connectionProfileServiceProvider).delete(profile.id);
    }
  }

  String _authLabel(BuildContext context, AuthenticationKind kind) {
    switch (kind) {
      case AuthenticationKind.password:
        return context.l10n.profilePassword;
      case AuthenticationKind.key:
        return context.l10n.profileSshKey;
      case AuthenticationKind.interactive:
        return context.l10n.profileInteractive;
    }
  }
}

class _ProfileDialog extends StatefulWidget {
  const _ProfileDialog({
    required this.identities,
    required this.onSubmit,
    this.existing,
  });

  final ConnectionProfile? existing;
  final List<SshIdentity> identities;
  final Future<void> Function(SaveConnectionProfileInput input) onSubmit;

  @override
  State<_ProfileDialog> createState() => _ProfileDialogState();
}

class _ProfileDialogState extends State<_ProfileDialog> {
  late final TextEditingController _aliasController;
  late final TextEditingController _hostController;
  late final TextEditingController _portController;
  late final TextEditingController _usernameController;
  late final TextEditingController _pathController;
  late final TextEditingController _passwordController;
  late AuthenticationKind _authKind;
  String? _identityId;
  bool _rememberPassword = false;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final profile = widget.existing;
    _aliasController = TextEditingController(text: profile?.alias ?? '');
    _hostController = TextEditingController(text: profile?.host ?? '');
    _portController = TextEditingController(
      text: (profile?.port ?? 22).toString(),
    );
    _usernameController = TextEditingController(text: profile?.username ?? '');
    _pathController = TextEditingController(text: profile?.initialPath ?? '');
    _passwordController = TextEditingController();
    _authKind = profile?.authenticationKind ?? AuthenticationKind.password;
    _identityId = profile?.identityId;
    _rememberPassword = profile?.secretReference != null;
  }

  @override
  void dispose() {
    _aliasController.dispose();
    _hostController.dispose();
    _portController.dispose();
    _usernameController.dispose();
    _pathController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return material.AlertDialog(
      title: Text(
        widget.existing == null
            ? context.l10n.connectionNewProfile
            : context.l10n.profileEditProfile,
      ),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              material.TextField(
                controller: _aliasController,
                decoration: material.InputDecoration(
                  labelText: context.l10n.profileAlias,
                ),
              ),
              const SizedBox(height: 12),
              material.TextField(
                controller: _hostController,
                decoration: material.InputDecoration(
                  labelText: context.l10n.profileServerOrIp,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: material.TextField(
                      controller: _portController,
                      keyboardType: TextInputType.number,
                      decoration: material.InputDecoration(
                        labelText: context.l10n.profilePort,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: material.TextField(
                      controller: _usernameController,
                      decoration: material.InputDecoration(
                        labelText: context.l10n.profileUsername,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              material.DropdownButtonFormField<AuthenticationKind>(
                isExpanded: true,
                itemHeight: null,
                initialValue: _authKind,
                decoration: material.InputDecoration(
                  labelText: context.l10n.profileAuthentication,
                ),
                items: [
                  material.DropdownMenuItem(
                    value: AuthenticationKind.password,
                    child: Text(context.l10n.profilePassword),
                  ),
                  material.DropdownMenuItem(
                    value: AuthenticationKind.key,
                    child: Text(context.l10n.profileSshKey),
                  ),
                  material.DropdownMenuItem(
                    value: AuthenticationKind.interactive,
                    child: Text(context.l10n.profileInteractive),
                  ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _authKind = value;
                    if (_authKind != AuthenticationKind.password) {
                      _rememberPassword = false;
                    }
                    if (_authKind != AuthenticationKind.key) {
                      _identityId = null;
                    }
                  });
                },
              ),
              if (_authKind == AuthenticationKind.key) ...[
                const SizedBox(height: 12),
                material.DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _identityId,
                  decoration: material.InputDecoration(
                    labelText: context.l10n.profileSshIdentity,
                  ),
                  items: widget.identities
                      .map(
                        (identity) => material.DropdownMenuItem(
                          value: identity.id,
                          child: Text(
                            '${identity.label} · ${identity.fingerprint}',
                          ),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (value) => setState(() => _identityId = value),
                ),
              ],
              if (_authKind == AuthenticationKind.password) ...[
                const SizedBox(height: 12),
                material.TextField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: material.InputDecoration(
                    labelText: context.l10n.profilePassword,
                    hintText: context.l10n.profileOptionalIfAlreadySaved,
                  ),
                ),
                material.CheckboxListTile(
                  value: _rememberPassword,
                  onChanged: (value) =>
                      setState(() => _rememberPassword = value ?? false),
                  title: Text(context.l10n.profileRememberPassword),
                  controlAffinity: material.ListTileControlAffinity.leading,
                ),
              ],
              const SizedBox(height: 12),
              material.TextField(
                controller: _pathController,
                decoration: material.InputDecoration(
                  labelText: context.l10n.profileInitialRemoteDirectoryOptional,
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  context.l10n.diagnostic(_errorMessage!),
                  style: const TextStyle(color: material.Colors.red),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        material.TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: Text(context.l10n.commonCancel),
        ),
        material.FilledButton(
          onPressed: _isSaving ? null : _submit,
          child: _isSaving
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: material.CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(context.l10n.commonSave),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final port = int.tryParse(_portController.text.trim()) ?? 0;
      await widget.onSubmit(
        SaveConnectionProfileInput(
          id: widget.existing?.id,
          alias: _aliasController.text,
          host: _hostController.text,
          port: port,
          username: _usernameController.text,
          authenticationKind: _authKind,
          identityId: _identityId,
          initialPath: _pathController.text,
          rememberPassword: _rememberPassword,
          password: _passwordController.text,
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } on ProfileValidationException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } catch (error) {
      if (mounted) setState(() => _errorMessage = 'profile_save_failed');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }
}
