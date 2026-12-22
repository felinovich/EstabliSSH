import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' as material;
import 'package:establissh/core/localization/diagnostics.dart';
import 'package:establissh/core/localization/formatters.dart';

import '../../../../app/providers.dart';
import '../../../../core/ui/adaptive/adaptive_scaffold.dart';
import '../../../../core/ui/adaptive/workspace.dart';
import '../../../../core/ui/adaptive/notice.dart';
import '../../../../core/utils/opaque_id.dart';
import '../../../connections/domain/entities/connection_profile.dart';
import '../../../sessions/domain/entities/ssh_session.dart';
import '../../domain/entities/tunnel_configuration.dart';
import '../../domain/entities/tunnel_failure.dart';
import '../../domain/entities/tunnel_session.dart';
import '../../domain/entities/tunnel_state.dart';
import '../../domain/entities/tunnel_type.dart';

class TunnelsPage extends ConsumerStatefulWidget {
  const TunnelsPage({super.key});

  @override
  ConsumerState<TunnelsPage> createState() => _TunnelsPageState();
}

class _TunnelsPageState extends ConsumerState<TunnelsPage> {
  String? _selectedSessionId;

  @override
  Widget build(BuildContext context) {
    final platform = ref.watch(appPlatformProvider);
    final sessionsAsync = ref.watch(sshSessionsProvider);
    ref.watch(profilesProvider.future);
    final configsAsync = ref.watch(tunnelConfigurationsProvider);
    final tunnelSessionsAsync = ref.watch(tunnelSessionsProvider);
    final capabilities = ref.watch(tunnelManagerProvider).capabilities();

    return AdaptiveScaffold(
      platform: platform,
      title: context.l10n.navSshTunnels,
      child: material.Material(
        color: material.Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: sessionsAsync.when(
            data: (sessions) {
              final connected = sessions
                  .where((item) => item.state == SshSessionState.connected)
                  .toList(growable: false);
              if (!connected.any((item) => item.id == _selectedSessionId)) {
                _selectedSessionId = connected.isEmpty
                    ? null
                    : connected.first.id;
              }
              final runtimeMap = <String, TunnelSession>{
                for (final item
                    in tunnelSessionsAsync.asData?.value ??
                        const <TunnelSession>[])
                  item.configuration.id: item,
              };

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Flexible(
                    fit: FlexFit.loose,
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          Text(
                            '${context.l10n.commonLocal}: ${capabilities.supportsLocal ? context.l10n.commonYes : context.l10n.commonNo} · '
                            '${context.l10n.commonRemote}: ${capabilities.supportsRemote ? context.l10n.commonYes : context.l10n.commonNo} · '
                            '${context.l10n.tunnelDynamic}: ${capabilities.supportsDynamic ? context.l10n.commonYes : context.l10n.commonNo} · '
                            '${context.l10n.tunnelJumpHost}: ${capabilities.supportsJumpHost ? context.l10n.commonYes : context.l10n.commonPending}',
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              SizedBox(
                                width: 300,
                                child: material.DropdownButtonFormField<String>(
                                  isExpanded: true,
                                  initialValue: _selectedSessionId,
                                  decoration: material.InputDecoration(
                                    labelText:
                                        context.l10n.tunnelActiveSshSession,
                                  ),
                                  items: connected
                                      .map(
                                        (item) => material.DropdownMenuItem(
                                          value: item.id,
                                          child: Text(
                                            '${item.profileAlias} · ${item.username}@${item.host}:${item.port}',
                                          ),
                                        ),
                                      )
                                      .toList(growable: false),
                                  onChanged: (value) => setState(() {
                                    _selectedSessionId = value;
                                  }),
                                ),
                              ),

                              material.FilledButton.icon(
                                onPressed: () =>
                                    _openConfigurationDialog(context),
                                icon: const material.Icon(material.Icons.add),
                                label: Text(context.l10n.tunnelNewTunnel),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: configsAsync.when(
                      data: (configs) {
                        if (configs.isEmpty) {
                          return WorkspaceEmpty(
                            material.Icons.route_outlined,
                            context.l10n.tunnelNoTunnelConfigurations,
                          );
                        }
                        return material.ListView.separated(
                          itemCount: configs.length,
                          separatorBuilder: (_, _) => const material.Divider(),
                          itemBuilder: (context, index) {
                            final config = configs[index];
                            final runtime = runtimeMap[config.id];
                            final state = runtime?.state ?? TunnelState.stopped;
                            return WorkspaceRow(
                              icon: material.Icons.route_outlined,
                              title: Text(config.name),
                              subtitle: Text(
                                '${_typeLabel(config.type)} · '
                                '${context.l10n.tunnelListeningOn} ${runtime?.effectiveListenAddress ?? config.listenAddress}:${runtime?.effectiveListenPort ?? config.listenPort}\n'
                                '${_destinationLabel(config)}\n'
                                '${_stateLabel(state)}'
                                '${runtime?.lastError != null ? '\n${context.l10n.diagnostic(runtime!.lastError)}' : ''}'
                                '${config.lastError != null ? '\n${context.l10n.diagnostic(config.lastError)}' : ''}',
                              ),
                              trailing: Wrap(
                                spacing: 4,
                                children: [
                                  if (state == TunnelState.active ||
                                      state == TunnelState.starting ||
                                      state == TunnelState.stopping)
                                    material.TextButton(
                                      onPressed: () => _stopTunnel(config.id),
                                      child: Text(context.l10n.tunnelStop),
                                    )
                                  else
                                    material.TextButton(
                                      onPressed: _selectedSessionId == null
                                          ? null
                                          : () => _startTunnel(config.id),
                                      child: Text(context.l10n.tunnelStart),
                                    ),
                                  material.IconButton(
                                    tooltip: context.l10n.commonEdit,
                                    onPressed: () => _openConfigurationDialog(
                                      context,
                                      existing: config,
                                    ),
                                    icon: const material.Icon(
                                      material.Icons.edit,
                                    ),
                                  ),
                                  material.IconButton(
                                    tooltip: context.l10n.commonDelete,
                                    onPressed: () =>
                                        _deleteConfiguration(config.id),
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
                      loading: () => const Center(
                        child: material.CircularProgressIndicator(),
                      ),
                    ),
                  ),
                ],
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

  Future<void> _openConfigurationDialog(
    BuildContext context, {
    TunnelConfiguration? existing,
  }) async {
    final profiles = await ref.read(profilesProvider.future);
    if (!context.mounted) return;
    await material.showDialog<void>(
      context: context,
      builder: (context) => _TunnelConfigurationDialog(
        existing: existing,
        profileItems: profiles,
        onSubmit: (configuration) async {
          await ref
              .read(tunnelManagerProvider)
              .saveConfiguration(configuration);
        },
      ),
    );
  }

  Future<void> _startTunnel(String configurationId) async {
    final sessionId = _selectedSessionId;
    if (sessionId == null) {
      if (mounted) showNotice(context, (l) => l.tunnelSelectAConnectedSession);
      return;
    }
    try {
      await ref
          .read(tunnelManagerProvider)
          .startTunnel(configurationId: configurationId, sessionId: sessionId);
      if (mounted) showNotice(context, (l) => l.tunnelStarted);
    } catch (error) {
      if (mounted) {
        showNotice(
          context,
          (l) => l.diagnostic(
            error is TunnelFailure ? error.code : 'start_failed',
          ),
        );
      }
    }
  }

  Future<void> _stopTunnel(String configurationId) async {
    await ref.read(tunnelManagerProvider).stopTunnel(configurationId);
    if (mounted) showNotice(context, (l) => l.tunnelStopped);
  }

  Future<void> _deleteConfiguration(String configurationId) async {
    await ref.read(tunnelManagerProvider).deleteConfiguration(configurationId);
  }

  String _typeLabel(TunnelType type) {
    switch (type) {
      case TunnelType.local:
        return context.l10n.commonLocal;
      case TunnelType.remote:
        return context.l10n.commonRemote;
      case TunnelType.dynamic:
        return context.l10n.tunnelDynamic;
    }
  }

  String _destinationLabel(TunnelConfiguration config) {
    if (config.type == TunnelType.dynamic) {
      return context.l10n.tunnelDynamicDestination;
    }
    return '${context.l10n.securityDestination} ${config.destinationAddress}:${config.destinationPort}';
  }

  String _stateLabel(TunnelState state) {
    switch (state) {
      case TunnelState.stopped:
        return context.l10n.tunnelStoppedState;
      case TunnelState.starting:
        return context.l10n.tunnelStarting;
      case TunnelState.active:
        return context.l10n.tunnelActiveState;
      case TunnelState.stopping:
        return context.l10n.tunnelStopping;
      case TunnelState.interrupted:
        return context.l10n.tunnelInterrupted;
      case TunnelState.failed:
        return context.l10n.commonFailed;
    }
  }
}

class _TunnelConfigurationDialog extends StatefulWidget {
  const _TunnelConfigurationDialog({
    required this.profileItems,
    required this.onSubmit,
    this.existing,
  });

  final TunnelConfiguration? existing;
  final List<ConnectionProfile> profileItems;
  final Future<void> Function(TunnelConfiguration configuration) onSubmit;

  @override
  State<_TunnelConfigurationDialog> createState() =>
      _TunnelConfigurationDialogState();
}

class _TunnelConfigurationDialogState
    extends State<_TunnelConfigurationDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _listenAddressController;
  late final TextEditingController _listenPortController;
  late final TextEditingController _destinationAddressController;
  late final TextEditingController _destinationPortController;
  late TunnelType _type;
  late String? _profileId;
  bool _allowExternal = false;
  String? _errorMessage;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _listenAddressController = TextEditingController(
      text: existing?.listenAddress ?? '127.0.0.1',
    );
    _listenPortController = TextEditingController(
      text: (existing?.listenPort ?? 9000).toString(),
    );
    _destinationAddressController = TextEditingController(
      text: existing?.destinationAddress ?? '',
    );
    _destinationPortController = TextEditingController(
      text: existing?.destinationPort?.toString() ?? '',
    );
    _type = existing?.type ?? TunnelType.local;
    _profileId = existing?.profileId;
    if (_profileId == null && widget.profileItems.isNotEmpty) {
      _profileId = widget.profileItems.first.id;
    }
    _allowExternal = existing?.allowExternalExposure ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _listenAddressController.dispose();
    _listenPortController.dispose();
    _destinationAddressController.dispose();
    _destinationPortController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return material.AlertDialog(
      title: Text(
        widget.existing == null
            ? context.l10n.tunnelNewTunnel
            : context.l10n.tunnelEditTunnel,
      ),
      content: SizedBox(
        width: 580,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              material.TextField(
                controller: _nameController,
                decoration: material.InputDecoration(
                  labelText: context.l10n.commonName,
                ),
              ),
              const SizedBox(height: 8),
              material.DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _profileId,
                decoration: material.InputDecoration(
                  labelText: context.l10n.tunnelLinkedProfile,
                ),
                items: widget.profileItems
                    .map(
                      (item) => material.DropdownMenuItem<String>(
                        value: item.id,
                        child: Text(item.alias),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (value) => setState(() {
                  _profileId = value;
                }),
              ),
              const SizedBox(height: 8),
              material.DropdownButtonFormField<TunnelType>(
                isExpanded: true,
                itemHeight: null,
                initialValue: _type,
                decoration: material.InputDecoration(
                  labelText: context.l10n.tunnelTunnelType,
                ),
                items: TunnelType.values
                    .map(
                      (type) => material.DropdownMenuItem(
                        value: type,
                        child: Text(switch (type) {
                          TunnelType.local => context.l10n.commonLocal,
                          TunnelType.remote => context.l10n.commonRemote,
                          TunnelType.dynamic =>
                            context.l10n.tunnelDynamicOption,
                        }),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (value) => setState(() {
                  _type = value ?? TunnelType.local;
                }),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: material.TextField(
                      controller: _listenAddressController,
                      decoration: material.InputDecoration(
                        labelText: context.l10n.tunnelListeningAddress,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 130,
                    child: material.TextField(
                      controller: _listenPortController,
                      keyboardType: TextInputType.number,
                      decoration: material.InputDecoration(
                        labelText: context.l10n.profilePort,
                      ),
                    ),
                  ),
                ],
              ),
              if (_type != TunnelType.dynamic) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: material.TextField(
                        controller: _destinationAddressController,
                        decoration: material.InputDecoration(
                          labelText: context.l10n.tunnelDestinationAddress,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 130,
                      child: material.TextField(
                        controller: _destinationPortController,
                        keyboardType: TextInputType.number,
                        decoration: material.InputDecoration(
                          labelText: context.l10n.tunnelDestinationPort,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              material.SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.l10n.tunnelAllowExposureOutsideTheLoopback),
                value: _allowExternal,
                onChanged: (value) => setState(() {
                  _allowExternal = value;
                }),
              ),
              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    context.l10n.diagnostic(_errorMessage!),
                    style: const TextStyle(color: material.Colors.red),
                  ),
                ),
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
          child: Text(context.l10n.commonSave),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    final profileId = _profileId;
    final listenPort = int.tryParse(_listenPortController.text.trim());
    final destinationPort = int.tryParse(
      _destinationPortController.text.trim(),
    );
    if (profileId == null ||
        _nameController.text.trim().isEmpty ||
        listenPort == null) {
      setState(() {
        _errorMessage = 'missing_fields';
      });
      return;
    }
    if (_type != TunnelType.dynamic &&
        (_destinationAddressController.text.trim().isEmpty ||
            destinationPort == null)) {
      setState(() {
        _errorMessage = 'missing_destination';
      });
      return;
    }
    final now = DateTime.now().toUtc();
    final existing = widget.existing;
    final configuration = TunnelConfiguration(
      id: existing?.id ?? newOpaqueId('tunnel'),
      name: _nameController.text.trim(),
      profileId: profileId,
      type: _type,
      listenAddress: _listenAddressController.text.trim(),
      listenPort: listenPort,
      destinationAddress: _type == TunnelType.dynamic
          ? null
          : _destinationAddressController.text.trim(),
      destinationPort: _type == TunnelType.dynamic ? null : destinationPort,
      allowExternalExposure: _allowExternal,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
      lastError: existing?.lastError,
    );

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await widget.onSubmit(configuration);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = error is TunnelFailure ? error.code : 'start_failed';
          _isSaving = false;
        });
      }
    }
  }
}
