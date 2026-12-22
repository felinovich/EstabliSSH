import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' as material;
import 'package:establissh/core/localization/diagnostics.dart';
import 'package:establissh/core/localization/formatters.dart';
import 'package:path/path.dart' as p;

import '../../../../app/providers.dart';
import '../../../../core/ui/adaptive/adaptive_scaffold.dart';
import '../../../../core/ui/adaptive/notice.dart';
import '../../../sessions/domain/entities/ssh_session.dart';
import '../../domain/entities/sync_models.dart';

class SynchronizationPage extends ConsumerStatefulWidget {
  const SynchronizationPage({super.key});

  @override
  ConsumerState<SynchronizationPage> createState() =>
      _SynchronizationPageState();
}

class _SynchronizationPageState extends ConsumerState<SynchronizationPage> {
  final _localRootController = TextEditingController();
  final _remoteRootController = TextEditingController(text: '.');
  final _includePatternsController = TextEditingController();
  final _excludePatternsController = TextEditingController();
  SyncDirection _direction = SyncDirection.localToRemote;
  bool _includeSubdirectories = true;
  bool _includeHidden = false;
  String? _selectedSessionId;
  SyncPlan? _plan;
  SyncResult? _result;
  bool _isComparing = false;
  bool _isExecuting = false;

  @override
  void dispose() {
    _localRootController.dispose();
    _remoteRootController.dispose();
    _includePatternsController.dispose();
    _excludePatternsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final platform = ref.watch(appPlatformProvider);
    final sessionsAsync = ref.watch(sshSessionsProvider);
    return AdaptiveScaffold(
      platform: platform,
      title: context.l10n.navSynchronization,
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
              return Column(
                children: [
                  Flexible(
                    fit: FlexFit.loose,
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          _buildForm(connected),
                          const SizedBox(height: 8),
                          Wrap(
                            children: [
                              material.FilledButton.icon(
                                onPressed: _isComparing ? null : _compare,
                                icon: const material.Icon(
                                  material.Icons.find_in_page,
                                ),
                                label: Text(context.l10n.syncCompare),
                              ),
                              const SizedBox(width: 8),
                              material.FilledButton.icon(
                                onPressed: _plan == null || _isExecuting
                                    ? null
                                    : _execute,
                                icon: const material.Icon(
                                  material.Icons.play_arrow,
                                ),
                                label: Text(context.l10n.syncExecutePlan),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (_result != null)
                            material.Card(
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Text(
                                  '${context.l10n.syncCompared}: ${context.formats.integer(_result!.compared)} · '
                                  '${context.l10n.syncQueued}: ${context.formats.integer(_result!.queuedTransfers)} · '
                                  '${context.l10n.syncDirectories}: ${context.formats.integer(_result!.createdDirectories)} · '
                                  '${context.l10n.syncConflicts}: ${context.formats.integer(_result!.conflicts)} · '
                                  '${context.l10n.syncErrors}: ${context.formats.integer(_result!.errors)} · '
                                  '${context.formats.bytes(_result!.bytesQueued)}',
                                ),
                              ),
                            ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),
                  Expanded(child: _buildPlanList()),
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

  Widget _buildForm(List<SshSession> sessions) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: material.DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _selectedSessionId,
                decoration: material.InputDecoration(
                  labelText: context.l10n.commonSshSession,
                ),
                items: sessions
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
            const SizedBox(width: 8),
            Expanded(
              child: material.DropdownButtonFormField<SyncDirection>(
                isExpanded: true,
                initialValue: _direction,
                decoration: material.InputDecoration(
                  labelText: context.l10n.syncDirection,
                ),
                items: SyncDirection.values
                    .map(
                      (direction) => material.DropdownMenuItem(
                        value: direction,
                        child: Text(
                          direction == SyncDirection.localToRemote
                              ? context.l10n.syncLocalRemote
                              : context.l10n.syncRemoteLocal,
                        ),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (value) => setState(() {
                  _direction = value ?? SyncDirection.localToRemote;
                }),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: material.TextField(
                controller: _localRootController,
                decoration: material.InputDecoration(
                  labelText: context.l10n.syncLocalDirectory,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: material.TextField(
                controller: _remoteRootController,
                decoration: material.InputDecoration(
                  labelText: context.l10n.syncRemoteDirectory,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: material.TextField(
                controller: _includePatternsController,
                decoration: material.InputDecoration(
                  labelText: context.l10n.syncIncludePatternsCommaSeparated,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: material.TextField(
                controller: _excludePatternsController,
                decoration: material.InputDecoration(
                  labelText: context.l10n.syncExcludePatternsCommaSeparated,
                ),
              ),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: material.CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.l10n.syncIncludeSubdirectories),
                value: _includeSubdirectories,
                onChanged: (value) => setState(() {
                  _includeSubdirectories = value ?? true;
                }),
              ),
            ),
            Expanded(
              child: material.CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.l10n.syncIncludeHiddenFiles),
                value: _includeHidden,
                onChanged: (value) => setState(() {
                  _includeHidden = value ?? false;
                }),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPlanList() {
    final plan = _plan;
    if (plan == null) {
      return Center(child: Text(context.l10n.syncRunAComparisonToPreview));
    }
    return material.ListView.separated(
      itemCount: plan.entries.length,
      separatorBuilder: (_, _) => const material.Divider(),
      itemBuilder: (context, index) {
        final entry = plan.entries[index];
        return material.CheckboxListTile(
          value: entry.selected,
          onChanged: (value) {
            setState(() {
              plan.entries[index] = entry.copyWith(selected: value ?? false);
            });
          },
          title: Text(
            '${entry.relativePath} · ${switch (entry.action) {
              SyncAction.createDirectory => context.l10n.syncCreateDirectory,
              SyncAction.copyFile => context.l10n.syncCopyFile,
              SyncAction.updateFile => context.l10n.syncUpdateFile,
              SyncAction.keep => context.l10n.syncKeep,
              SyncAction.exclude => context.l10n.syncExclude,
              SyncAction.conflict => context.l10n.syncConflict,
              SyncAction.unsupported => context.l10n.syncUnsupported,
            }}',
          ),
          subtitle: Text(
            '${context.l10n.diagnostic(entry.reason)}\n'
            '${context.l10n.syncSource}: ${entry.sourcePath}\n'
            '${context.l10n.securityDestination}: ${entry.destinationPath}',
          ),
          secondary: Icon(_iconForAction(entry.action)),
        );
      },
    );
  }

  IconData _iconForAction(SyncAction action) {
    switch (action) {
      case SyncAction.createDirectory:
        return material.Icons.create_new_folder;
      case SyncAction.copyFile:
        return material.Icons.file_copy;
      case SyncAction.updateFile:
        return material.Icons.update;
      case SyncAction.keep:
        return material.Icons.check;
      case SyncAction.exclude:
        return material.Icons.block;
      case SyncAction.conflict:
        return material.Icons.warning;
      case SyncAction.unsupported:
        return material.Icons.error_outline;
    }
  }

  Future<void> _compare() async {
    final sessionId = _selectedSessionId;
    if (sessionId == null) {
      if (mounted) showNotice(context, (l) => l.syncSelectAnActiveSshSession);
      return;
    }
    final localRoot = _localRootController.text.trim();
    final remoteRoot = _remoteRootController.text.trim();
    if (localRoot.isEmpty || remoteRoot.isEmpty) {
      if (mounted) showNotice(context, (l) => l.syncBothDirectoriesRequired);
      return;
    }
    setState(() {
      _isComparing = true;
      _result = null;
    });
    try {
      final plan = await ref
          .read(syncServiceProvider)
          .buildPlan(
            sessionId: sessionId,
            configuration: SyncConfiguration(
              localRoot: p.normalize(localRoot),
              remoteRoot: p.posix.normalize(remoteRoot),
              direction: _direction,
              includeSubdirectories: _includeSubdirectories,
              includeHidden: _includeHidden,
              conflictPolicy: SyncConflictPolicy.ask,
              includePatterns: _parsePatterns(_includePatternsController.text),
              excludePatterns: _parsePatterns(_excludePatternsController.text),
            ),
          );
      setState(() {
        _plan = plan;
      });
    } catch (error) {
      if (mounted) showNotice(context, (l) => l.errorCompare);
    } finally {
      if (mounted) {
        setState(() {
          _isComparing = false;
        });
      }
    }
  }

  Future<void> _execute() async {
    final sessionId = _selectedSessionId;
    final plan = _plan;
    if (sessionId == null || plan == null) return;
    setState(() => _isExecuting = true);
    try {
      final result = await ref
          .read(syncServiceProvider)
          .executePlan(sessionId: sessionId, plan: plan);
      setState(() {
        _result = result;
      });
      if (mounted) {
        showNotice(context, (l) => l.syncQueuedNotice);
      }
    } catch (error) {
      if (mounted) showNotice(context, (l) => l.errorExecute);
    } finally {
      if (mounted) {
        setState(() => _isExecuting = false);
      }
    }
  }

  List<String> _parsePatterns(String text) {
    return text
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }
}
