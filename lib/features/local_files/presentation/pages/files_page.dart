import 'package:file_picker/file_picker.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' as material;
import 'package:establissh/core/localization/diagnostics.dart';
import 'package:establissh/core/localization/formatters.dart';
import 'package:path/path.dart' as p;

import '../../../../app/providers.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../core/filesystem/directory_listing.dart';
import '../../../../core/filesystem/file_bookmark.dart';
import '../../../../core/filesystem/file_entry.dart';
import '../../../../core/filesystem/file_list_options.dart';
import '../../../../core/ui/adaptive/adaptive_scaffold.dart';
import '../../../../core/ui/adaptive/workspace.dart';
import '../../../../core/ui/adaptive/notice.dart';
import '../../../../core/utils/opaque_id.dart';
import '../../../sessions/domain/entities/ssh_session.dart';
import '../../../transfers/domain/entities/transfer_task.dart';

class FilesPage extends ConsumerStatefulWidget {
  const FilesPage({super.key});

  @override
  ConsumerState<FilesPage> createState() => _FilesPageState();
}

class _FilesPageState extends ConsumerState<FilesPage> {
  final _localSearchController = TextEditingController();
  final _remoteSearchController = TextEditingController();

  _ExplorerState _local = _ExplorerState();
  _ExplorerState _remote = _ExplorerState();
  String? _selectedSessionId;
  bool _showRemote = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialLocal();
    });
  }

  @override
  void dispose() {
    _localSearchController.dispose();
    _remoteSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final platform = ref.watch(appPlatformProvider);
    final sessionsAsync = ref.watch(sshSessionsProvider);
    final bookmarksAsync = ref.watch(fileBookmarksProvider);

    return AdaptiveScaffold(
      platform: platform,
      title: context.l10n.filesLocalAndRemoteFileBrowser,
      child: material.Material(
        color: material.Colors.transparent,
        child: Padding(
          padding: EdgeInsets.zero,
          child: sessionsAsync.when(
            data: (sessions) {
              _ensureSelectedSession(sessions);
              final connected = sessions
                  .where((s) => s.state == SshSessionState.connected)
                  .toList(growable: false);
              final bookmarks =
                  bookmarksAsync.asData?.value ?? const <FileBookmark>[];
              final compact =
                  MediaQuery.sizeOf(context).width < 840 ||
                  MediaQuery.textScalerOf(context).scale(14) > 20;
              final local = _buildLocalPanel(
                context,
                bookmarks
                    .where((b) => b.side == FileBookmarkSide.local)
                    .toList(),
              );
              final remote = _buildRemotePanel(
                context,
                bookmarks
                    .where((b) => b.side == FileBookmarkSide.remote)
                    .toList(),
              );
              return LayoutBuilder(
                builder: (context, area) => Column(
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: area.maxHeight * .36,
                      ),
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            _buildTopBar(context, connected),
                            if (compact)
                              Wrap(
                                children: [
                                  for (final side in [false, true])
                                    Semantics(
                                      selected: _showRemote == side,
                                      child: material.TextButton(
                                        style: material.TextButton.styleFrom(
                                          backgroundColor: _showRemote == side
                                              ? WorkspaceColors.of(context)
                                                    .selection
                                              : null,
                                        ),
                                        onPressed: () =>
                                            setState(() => _showRemote = side),
                                        child: Text(
                                          side
                                              ? context.l10n.commonRemote
                                              : context.l10n.commonLocal,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: compact
                          ? IndexedStack(
                              index: _showRemote ? 1 : 0,
                              children: [local, remote],
                            )
                          : Row(
                              children: [
                                Expanded(child: local),
                                const SizedBox(width: 14),
                                Expanded(child: remote),
                              ],
                            ),
                    ),
                  ],
                ),
              );
            },
            loading: () =>
                const Center(child: material.CircularProgressIndicator()),
            error: (error, stackTrace) =>
                Center(child: Text(context.l10n.errorLoad)),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(
    BuildContext context,
    List<SshSession> connectedSessions,
  ) {
    final selectedSession = connectedSessions
        .where((session) => session.id == _selectedSessionId)
        .toList(growable: false);
    final large =
        MediaQuery.sizeOf(context).width >= 1180 &&
        MediaQuery.textScalerOf(context).scale(14) <= 15;
    Widget command(String label, IconData icon, VoidCallback? action) => large
        ? material.TextButton.icon(
            onPressed: action,
            icon: Icon(icon, size: 18),
            label: Text(label),
          )
        : material.IconButton(
            tooltip: label,
            onPressed: action,
            icon: Icon(icon),
          );
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 8),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: MediaQuery.sizeOf(context).width < 550 ? 360 : 324,
            child: material.DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _selectedSessionId,
              decoration: material.InputDecoration(
                labelText: MediaQuery.sizeOf(context).width < 550
                    ? context.l10n.commonSshSession
                    : context.l10n.filesSshSessionForRemotePanel,
              ),
              items: connectedSessions
                  .map(
                    (session) => material.DropdownMenuItem(
                      value: session.id,
                      child: Text(
                        '${session.profileAlias} · ${session.username}@${session.host}:${session.port}',
                      ),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (value) async {
                setState(() {
                  _selectedSessionId = value;
                  _remote = _remote.copyWith(
                    currentPath: null,
                    listing: null,
                    selectedPaths: const <String>{},
                  );
                });
                if (value != null) {
                  await _loadInitialRemote(value);
                }
              },
            ),
          ),

          command(
            context.l10n.filesUploadSelection,
            material.Icons.upload,
            connectedSessions.isEmpty ||
                    _local.selectedPaths.isEmpty ||
                    _remote.currentPath == null
                ? null
                : () => _queueUploads(selectedSession: selectedSession),
          ),
          command(
            context.l10n.filesDownloadSelection,
            material.Icons.download,
            connectedSessions.isEmpty ||
                    _remote.selectedPaths.isEmpty ||
                    _local.currentPath == null
                ? null
                : () => _queueDownloads(selectedSession: selectedSession),
          ),
          material.IconButton(
            tooltip: context.l10n.filesViewQueue,
            icon: const Icon(material.Icons.swap_vert),
            onPressed: () => context.go('/transfers'),
          ),
          material.IconButton(
            tooltip: context.l10n.filesSelectLocalFolder,
            icon: const Icon(material.Icons.folder_open),
            onPressed: _pickLocalDirectory,
          ),
        ],
      ),
    );
  }

  Widget _buildLocalPanel(BuildContext context, List<FileBookmark> bookmarks) {
    final localCapabilities = ref.read(localFileSystemProvider).capabilities();
    return _ExplorerPanel(
      title: context.l10n.commonLocal,
      state: _local,
      bookmarks: bookmarks,
      searchController: _localSearchController,
      onBack: _local.canGoBack ? () => _loadLocal(_local.backPath!) : null,
      onForward: _local.canGoForward
          ? () => _loadLocal(_local.forwardPath!)
          : null,
      onUp: _local.currentPath == null
          ? null
          : () => _loadLocal(
              ref.read(localFileSystemProvider).parentOf(_local.currentPath!),
            ),
      onRefresh: _local.currentPath == null
          ? null
          : () => _loadLocal(_local.currentPath!, fromHistory: false),
      onToggleHidden: (value) =>
          _updateLocalOptions(_local.options.copyWith(showHidden: value)),
      onSortChanged: (field) =>
          _updateLocalOptions(_local.options.copyWith(sortField: field)),
      onToggleAscending: () => _updateLocalOptions(
        _local.options.copyWith(ascending: !_local.options.ascending),
      ),
      onSearchChanged: (value) =>
          _updateLocalOptions(_local.options.copyWith(query: value)),
      onOpenEntry: (entry) {
        if (entry.isDirectory) {
          return _loadLocal(entry.path);
        }
        return Future<void>.value();
      },
      onToggleSelection: (entry, selected) {
        setState(() {
          final updated = {..._local.selectedPaths};
          if (selected) {
            updated.add(entry.path);
          } else {
            updated.remove(entry.path);
          }
          _local = _local.copyWith(selectedPaths: updated);
        });
      },
      onCreateFolder: _createLocalDirectory,
      onRename: _renameLocal,
      onMove: _moveLocal,
      onDelete: _deleteLocal,
      onEditPermissions: localCapabilities.supportsPermissions
          ? _setLocalPermissions
          : null,
      onAddBookmark: () =>
          _saveBookmark(side: FileBookmarkSide.local, path: _local.currentPath),
      onOpenBookmark: (bookmark) => _loadLocal(bookmark.location),
    );
  }

  Widget _buildRemotePanel(BuildContext context, List<FileBookmark> bookmarks) {
    final hasSession = _selectedSessionId != null;
    return _ExplorerPanel(
      title: context.l10n.commonRemote,
      state: _remote,
      bookmarks: bookmarks,
      searchController: _remoteSearchController,
      disabledReason: hasSession
          ? null
          : context.l10n.filesSelectAConnectedSshSession,
      onBack: _remote.canGoBack && hasSession
          ? () => _loadRemote(_remote.backPath!)
          : null,
      onForward: _remote.canGoForward && hasSession
          ? () => _loadRemote(_remote.forwardPath!)
          : null,
      onUp: _remote.currentPath == null || !hasSession
          ? null
          : () => _loadRemote(
              ref.read(remoteFileSystemProvider).parentOf(_remote.currentPath!),
            ),
      onRefresh: _remote.currentPath == null || !hasSession
          ? null
          : () => _loadRemote(_remote.currentPath!, fromHistory: false),
      onToggleHidden: hasSession
          ? (value) => _updateRemoteOptions(
              _remote.options.copyWith(showHidden: value),
            )
          : null,
      onSortChanged: hasSession
          ? (field) =>
                _updateRemoteOptions(_remote.options.copyWith(sortField: field))
          : null,
      onToggleAscending: hasSession
          ? () => _updateRemoteOptions(
              _remote.options.copyWith(ascending: !_remote.options.ascending),
            )
          : null,
      onSearchChanged: hasSession
          ? (value) =>
                _updateRemoteOptions(_remote.options.copyWith(query: value))
          : null,
      onOpenEntry: hasSession
          ? (entry) {
              if (entry.isDirectory) {
                return _loadRemote(entry.path);
              }
              return Future<void>.value();
            }
          : null,
      onToggleSelection: hasSession
          ? (entry, selected) {
              setState(() {
                final updated = {..._remote.selectedPaths};
                if (selected) {
                  updated.add(entry.path);
                } else {
                  updated.remove(entry.path);
                }
                _remote = _remote.copyWith(selectedPaths: updated);
              });
            }
          : null,
      onCreateFolder: hasSession ? _createRemoteDirectory : null,
      onRename: hasSession ? _renameRemote : null,
      onMove: hasSession ? _moveRemote : null,
      onDelete: hasSession ? _deleteRemote : null,
      onEditPermissions: hasSession ? _setRemotePermissions : null,
      onAddBookmark: hasSession
          ? () => _saveBookmark(
              side: FileBookmarkSide.remote,
              path: _remote.currentPath,
            )
          : null,
      onOpenBookmark: hasSession
          ? (bookmark) => _loadRemote(bookmark.location)
          : null,
    );
  }

  Future<void> _loadInitialLocal() async {
    final localFs = ref.read(localFileSystemProvider);
    final initial = await localFs.resolveInitialDirectory();
    await _loadLocal(initial);
  }

  Future<void> _loadInitialRemote(String sessionId) async {
    final remoteFs = ref.read(remoteFileSystemProvider);
    final sessions =
        ref.read(sshSessionsProvider).asData?.value ?? const <SshSession>[];
    final selected = sessions
        .where((s) => s.id == sessionId)
        .toList(growable: false);
    String? preferredPath;
    if (selected.isNotEmpty) {
      final profile = await ref
          .read(connectionProfilesRepositoryProvider)
          .getById(selected.first.profileId);
      preferredPath = profile?.initialPath;
    }
    final initial = await remoteFs.resolveInitialDirectory(
      sessionId: sessionId,
      preferredPath: preferredPath,
    );
    await _loadRemote(initial);
  }

  Future<void> _loadLocal(String path, {bool fromHistory = true}) async {
    setState(() {
      _local = _local.copyWith(isLoading: true, errorMessage: null);
    });
    try {
      final listing = await ref
          .read(localFileSystemProvider)
          .listDirectory(path, _local.options);
      setState(() {
        _local = _local.withListing(listing, fromHistory: fromHistory);
      });
    } catch (error) {
      setState(() {
        _local = _local.copyWith(
          isLoading: false,
          errorMessage: error is PermissionDenied
              ? 'permission_denied'
              : 'load_failed',
        );
      });
    }
  }

  Future<void> _loadRemote(String path, {bool fromHistory = true}) async {
    final sessionId = _selectedSessionId;
    if (sessionId == null) return;
    setState(() {
      _remote = _remote.copyWith(isLoading: true, errorMessage: null);
    });
    try {
      final listing = await ref
          .read(remoteFileSystemProvider)
          .listDirectory(
            sessionId: sessionId,
            path: path,
            options: _remote.options,
          );
      setState(() {
        _remote = _remote.withListing(listing, fromHistory: fromHistory);
      });
    } catch (error) {
      setState(() {
        _remote = _remote.copyWith(
          isLoading: false,
          errorMessage: error is PermissionDenied
              ? 'permission_denied'
              : 'load_failed',
        );
      });
    }
  }

  Future<void> _pickLocalDirectory() async {
    final selected = await FilePicker.platform.getDirectoryPath(
      dialogTitle: context.l10n.filesSelectLocalFolder,
    );
    if (selected != null && selected.isNotEmpty) {
      await _loadLocal(selected);
    }
  }

  Future<void> _updateLocalOptions(FileListOptions options) async {
    setState(() => _local = _local.copyWith(options: options));
    if (_local.currentPath != null) {
      await _loadLocal(_local.currentPath!, fromHistory: false);
    }
  }

  Future<void> _updateRemoteOptions(FileListOptions options) async {
    setState(() => _remote = _remote.copyWith(options: options));
    if (_remote.currentPath != null) {
      await _loadRemote(_remote.currentPath!, fromHistory: false);
    }
  }

  Future<void> _createLocalDirectory() async {
    final name = await _askText((l) => l.filesNewFolder, (l) => l.commonName);
    final path = _local.currentPath;
    if (name == null || path == null) return;
    await _runGuarded(() async {
      await ref
          .read(localFileSystemProvider)
          .createDirectory(parentPath: path, name: name);
      await _loadLocal(path, fromHistory: false);
    });
  }

  Future<void> _createRemoteDirectory() async {
    final name = await _askText(
      (l) => l.filesNewRemoteFolder,
      (l) => l.commonName,
    );
    final path = _remote.currentPath;
    final sessionId = _selectedSessionId;
    if (name == null || path == null || sessionId == null) return;
    await _runGuarded(() async {
      await ref
          .read(remoteFileSystemProvider)
          .createDirectory(sessionId: sessionId, parentPath: path, name: name);
      await _loadRemote(path, fromHistory: false);
    });
  }

  Future<void> _renameLocal() async {
    if (_local.selectedPaths.length != 1) return;
    final source = _local.selectedPaths.first;
    final currentName = p.basename(source);
    final newName = await _askText(
      (l) => l.filesRename,
      (l) => l.filesNewName,
      initialValue: currentName,
    );
    if (newName == null) return;
    await _runGuarded(() async {
      await ref
          .read(localFileSystemProvider)
          .rename(path: source, newName: newName);
      if (_local.currentPath != null) {
        await _loadLocal(_local.currentPath!, fromHistory: false);
      }
    });
  }

  Future<void> _renameRemote() async {
    if (_remote.selectedPaths.length != 1 || _selectedSessionId == null) return;
    final source = _remote.selectedPaths.first;
    final currentName = p.posix.basename(source);
    final newName = await _askText(
      (l) => l.filesRenameRemotely,
      (l) => l.filesNewName,
      initialValue: currentName,
    );
    if (newName == null) return;
    await _runGuarded(() async {
      await ref
          .read(remoteFileSystemProvider)
          .rename(
            sessionId: _selectedSessionId!,
            path: source,
            newName: newName,
          );
      if (_remote.currentPath != null) {
        await _loadRemote(_remote.currentPath!, fromHistory: false);
      }
    });
  }

  Future<void> _moveLocal() async {
    if (_local.selectedPaths.isEmpty) return;
    final destination = await _askText(
      (l) => l.filesMoveLocally,
      (l) => l.filesDestinationFolder,
    );
    if (destination == null) return;
    await _runGuarded(() async {
      for (final item in _local.selectedPaths) {
        await ref
            .read(localFileSystemProvider)
            .move(path: item, targetDirectory: destination);
      }
      if (_local.currentPath != null) {
        await _loadLocal(_local.currentPath!, fromHistory: false);
      }
    });
  }

  Future<void> _moveRemote() async {
    if (_remote.selectedPaths.isEmpty || _selectedSessionId == null) return;
    final destination = await _askText(
      (l) => l.filesMoveRemotely,
      (l) => l.filesRemoteDestinationFolder,
    );
    if (destination == null) return;
    await _runGuarded(() async {
      for (final item in _remote.selectedPaths) {
        await ref
            .read(remoteFileSystemProvider)
            .move(
              sessionId: _selectedSessionId!,
              path: item,
              targetDirectory: destination,
            );
      }
      if (_remote.currentPath != null) {
        await _loadRemote(_remote.currentPath!, fromHistory: false);
      }
    });
  }

  Future<void> _deleteLocal() async {
    if (_local.selectedPaths.isEmpty) return;
    final approved = await _askConfirm(
      (l) => l.filesDeleteLocally,
      (l) => l.confirmDeletion(_local.selectedPaths.length),
    );
    if (!approved) return;
    final count = _local.selectedPaths.length;
    await _runGuarded(() async {
      for (final path in _local.selectedPaths) {
        final stat = await ref.read(localFileSystemProvider).stat(path);
        await ref
            .read(localFileSystemProvider)
            .delete(path: path, recursive: stat.isDirectory);
      }
      if (mounted) showNotice(context, (l) => l.deletedItems(count));
      if (_local.currentPath != null) {
        await _loadLocal(_local.currentPath!, fromHistory: false);
      }
    });
  }

  Future<void> _deleteRemote() async {
    if (_remote.selectedPaths.isEmpty || _selectedSessionId == null) return;
    final approved = await _askConfirm(
      (l) => l.filesDeleteRemotely,
      (l) => l.confirmDeletion(_remote.selectedPaths.length),
    );
    if (!approved) return;
    final count = _remote.selectedPaths.length;
    await _runGuarded(() async {
      for (final path in _remote.selectedPaths) {
        final stat = await ref
            .read(remoteFileSystemProvider)
            .stat(
              sessionId: _selectedSessionId!,
              path: path,
              followLink: false,
            );
        await ref
            .read(remoteFileSystemProvider)
            .delete(
              sessionId: _selectedSessionId!,
              path: path,
              type: stat.type,
            );
      }
      if (mounted) showNotice(context, (l) => l.deletedItems(count));
      if (_remote.currentPath != null) {
        await _loadRemote(_remote.currentPath!, fromHistory: false);
      }
    });
  }

  Future<void> _setLocalPermissions() async {
    if (_local.selectedPaths.length != 1) return;
    final modeInput = await _askText(
      (l) => l.filesLocalPermissions,
      (l) => l.filesOctalModeEG644,
    );
    if (modeInput == null) return;
    final mode = int.tryParse(modeInput, radix: 8);
    if (mode == null) {
      if (mounted) showNotice(context, (l) => l.filesInvalidMode);
      return;
    }
    await _runGuarded(() async {
      await ref
          .read(localFileSystemProvider)
          .setPermissions(path: _local.selectedPaths.first, mode: mode);
      if (_local.currentPath != null) {
        await _loadLocal(_local.currentPath!, fromHistory: false);
      }
    });
  }

  Future<void> _setRemotePermissions() async {
    if (_remote.selectedPaths.length != 1 || _selectedSessionId == null) return;
    final modeInput = await _askText(
      (l) => l.filesRemotePermissions,
      (l) => l.filesOctalModeEG644,
    );
    if (modeInput == null) return;
    final mode = int.tryParse(modeInput, radix: 8);
    if (mode == null) {
      if (mounted) showNotice(context, (l) => l.filesInvalidMode);
      return;
    }
    await _runGuarded(() async {
      await ref
          .read(remoteFileSystemProvider)
          .setPermissions(
            sessionId: _selectedSessionId!,
            path: _remote.selectedPaths.first,
            mode: mode,
          );
      if (_remote.currentPath != null) {
        await _loadRemote(_remote.currentPath!, fromHistory: false);
      }
    });
  }

  Future<void> _saveBookmark({
    required FileBookmarkSide side,
    required String? path,
  }) async {
    if (path == null) return;
    final label = await _askText(
      (l) => l.filesSaveBookmark,
      (l) => l.commonName,
      initialValue: p.basename(path).isEmpty ? path : p.basename(path),
    );
    if (label == null) return;

    final sessions =
        ref.read(sshSessionsProvider).asData?.value ?? const <SshSession>[];
    final selectedSession = sessions
        .where((s) => s.id == _selectedSessionId)
        .toList(growable: false);
    final profileId =
        side == FileBookmarkSide.remote && selectedSession.isNotEmpty
        ? selectedSession.first.profileId
        : null;
    await _runGuarded(() async {
      await ref
          .read(fileBookmarksRepositoryProvider)
          .save(
            FileBookmark(
              id: newOpaqueId('bookmark'),
              profileId: profileId,
              side: side,
              label: label,
              location: path,
            ),
          );
    });
  }

  Future<String?> _askText(
    LocalizedMessage title,
    LocalizedMessage label, {
    String initialValue = '',
  }) async {
    final controller = TextEditingController(text: initialValue);
    final value = await material.showDialog<String>(
      context: context,
      builder: (context) => material.AlertDialog(
        title: Text(title(context.l10n)),
        content: material.TextField(
          controller: controller,
          decoration: material.InputDecoration(labelText: label(context.l10n)),
        ),
        actions: [
          material.TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.l10n.commonCancel),
          ),
          material.FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: Text(context.l10n.commonOk),
          ),
        ],
      ),
    );
    return value == null || value.isEmpty ? null : value;
  }

  Future<bool> _askConfirm(
    LocalizedMessage title,
    LocalizedMessage message,
  ) async {
    final approved = await material.showDialog<bool>(
      context: context,
      builder: (context) => material.AlertDialog(
        title: Text(title(context.l10n)),
        content: Text(message(context.l10n)),
        actions: [
          material.TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.commonCancel),
          ),
          material.FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.commonConfirm),
          ),
        ],
      ),
    );
    return approved ?? false;
  }

  Future<void> _runGuarded(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      if (mounted) {
        showNotice(
          context,
          (l) => error is PermissionDenied
              ? l.errorPermissionDenied
              : l.errorOperation,
        );
      }
    }
  }

  Future<void> _queueUploads({
    required List<SshSession> selectedSession,
  }) async {
    final session = selectedSession.isEmpty ? null : selectedSession.first;
    if (session == null || _remote.currentPath == null) return;
    final selected = _local.selectedPaths;
    if (selected.isEmpty) return;
    await _runGuarded(() async {
      await ref
          .read(transferQueueManagerProvider)
          .enqueueUploads(
            sessionId: session.id,
            profileId: session.profileId,
            hostFingerprint:
                session.hostFingerprint ??
                (throw StateError('host_unverified')),
            localPaths: selected,
            remoteDirectory: _remote.currentPath!,
            conflictPolicy: TransferConflictPolicy.ask,
          );
      if (mounted) showNotice(context, (l) => l.filesUploadsQueued);
    });
  }

  Future<void> _queueDownloads({
    required List<SshSession> selectedSession,
  }) async {
    final session = selectedSession.isEmpty ? null : selectedSession.first;
    if (session == null || _local.currentPath == null) return;
    final selected = _remote.selectedPaths;
    if (selected.isEmpty) return;
    await _runGuarded(() async {
      await ref
          .read(transferQueueManagerProvider)
          .enqueueDownloads(
            sessionId: session.id,
            profileId: session.profileId,
            hostFingerprint:
                session.hostFingerprint ??
                (throw StateError('host_unverified')),
            remotePaths: selected,
            localDirectory: _local.currentPath!,
            conflictPolicy: TransferConflictPolicy.ask,
          );
      if (mounted) showNotice(context, (l) => l.filesDownloadsQueued);
    });
  }

  void _ensureSelectedSession(List<SshSession> sessions) {
    final connected = sessions
        .where((s) => s.state == SshSessionState.connected)
        .toList(growable: false);
    if (connected.isEmpty) {
      _selectedSessionId = null;
      return;
    }
    final currentExists = connected.any((s) => s.id == _selectedSessionId);
    if (!currentExists) {
      _selectedSessionId = connected.first.id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _loadInitialRemote(_selectedSessionId!);
      });
    }
  }
}

class _ExplorerPanel extends StatelessWidget {
  const _ExplorerPanel({
    required this.title,
    required this.state,
    required this.bookmarks,
    required this.searchController,
    required this.onBack,
    required this.onForward,
    required this.onUp,
    required this.onRefresh,
    required this.onToggleHidden,
    required this.onSortChanged,
    required this.onToggleAscending,
    required this.onSearchChanged,
    required this.onOpenEntry,
    required this.onToggleSelection,
    required this.onCreateFolder,
    required this.onRename,
    required this.onMove,
    required this.onDelete,
    required this.onEditPermissions,
    required this.onAddBookmark,
    required this.onOpenBookmark,
    this.disabledReason,
  });

  final String title;
  final _ExplorerState state;
  final List<FileBookmark> bookmarks;
  final TextEditingController searchController;
  final VoidCallback? onBack;
  final VoidCallback? onForward;
  final VoidCallback? onUp;
  final VoidCallback? onRefresh;
  final ValueChanged<bool>? onToggleHidden;
  final ValueChanged<FileSortField>? onSortChanged;
  final VoidCallback? onToggleAscending;
  final ValueChanged<String>? onSearchChanged;
  final Future<void> Function(FileEntry entry)? onOpenEntry;
  final void Function(FileEntry entry, bool selected)? onToggleSelection;
  final Future<void> Function()? onCreateFolder;
  final Future<void> Function()? onRename;
  final Future<void> Function()? onMove;
  final Future<void> Function()? onDelete;
  final Future<void> Function()? onEditPermissions;
  final Future<void> Function()? onAddBookmark;
  final Future<void> Function(FileBookmark bookmark)? onOpenBookmark;
  final String? disabledReason;

  @override
  Widget build(BuildContext context) {
    final entries = state.listing?.entries ?? const <FileEntry>[];
    final l = context.l10n;
    final colors = WorkspaceColors.of(context);
    final dense =
        MediaQuery.sizeOf(context).width >= 840 &&
        MediaQuery.textScalerOf(context).scale(14) <= 16;
    material.PopupMenuItem<VoidCallback> action(
      String name,
      VoidCallback? callback,
    ) => material.PopupMenuItem(
      enabled: callback != null,
      value: callback,
      child: Text(name),
    );
    return WorkspacePanel(
      child: LayoutBuilder(
        builder: (context, area) => Column(
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: area.maxHeight * .57),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        children: [
                          Icon(
                            material.Icons.folder_outlined,
                            color: colors.accent,
                            size: 19,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              title,
                              style: TextStyle(
                                color: colors.ink,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          material.IconButton(
                            tooltip: l.filesRefresh,
                            onPressed: onRefresh,
                            icon: const Icon(material.Icons.refresh),
                          ),
                          material.PopupMenuButton<VoidCallback>(
                            onSelected: (call) => call(),
                            itemBuilder: (_) => [
                              action(l.filesNewFolder, onCreateFolder),
                              action(l.filesRename, onRename),
                              action(l.filesMove, onMove),
                              action(l.filesPermissions, onEditPermissions),
                              action(l.commonDelete, onDelete),
                              const material.PopupMenuDivider(),
                              action(l.filesBookmarkPath, onAddBookmark),
                              for (final bookmark in bookmarks)
                                action(
                                  bookmark.label,
                                  onOpenBookmark == null
                                      ? null
                                      : () => onOpenBookmark!(bookmark),
                                ),
                              material.CheckedPopupMenuItem(
                                checked: state.options.showHidden,
                                enabled: onToggleHidden != null,
                                value: () => onToggleHidden?.call(
                                  !state.options.showHidden,
                                ),
                                child: Text(l.filesShowHiddenFiles),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    ColoredBox(
                      color: colors.inset,
                      child: Row(
                        children: [
                          for (final button in [
                            (l.filesBack, onBack, material.Icons.arrow_back),
                            (
                              l.filesForward,
                              onForward,
                              material.Icons.arrow_forward,
                            ),
                            (
                              l.filesParentFolder,
                              onUp,
                              material.Icons.arrow_upward,
                            ),
                          ])
                            material.IconButton(
                              tooltip: button.$1,
                              onPressed: button.$2,
                              icon: Icon(button.$3, size: 18),
                            ),
                          Expanded(
                            child: Text(
                              state.currentPath ?? l.filesNoDirectory,
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 13,
                                color: colors.ink,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Row(
                        children: [
                          Expanded(
                            child: material.TextField(
                              controller: searchController,
                              enabled: onSearchChanged != null,
                              onChanged: onSearchChanged,
                              decoration: material.InputDecoration(
                                hintText: l.filesFilterByName,
                                prefixIcon: const Icon(
                                  material.Icons.search,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                          material.PopupMenuButton<FileSortField>(
                            enabled: onSortChanged != null,
                            initialValue: state.options.sortField,
                            onSelected: onSortChanged,
                            icon: const Icon(material.Icons.sort),
                            itemBuilder: (_) => [
                              for (final field in FileSortField.values)
                                material.PopupMenuItem(
                                  value: field,
                                  child: Text(switch (field) {
                                    FileSortField.name => l.commonName,
                                    FileSortField.size => l.filesSize,
                                    FileSortField.modifiedAt => l.filesDate,
                                    FileSortField.type => l.filesType,
                                  }),
                                ),
                            ],
                          ),
                          material.IconButton(
                            onPressed: onToggleAscending,
                            icon: Icon(
                              state.options.ascending
                                  ? material.Icons.arrow_upward
                                  : material.Icons.arrow_downward,
                            ),
                            tooltip: l.filesReverseOrder,
                          ),
                        ],
                      ),
                    ),
                    if (disabledReason != null || state.errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          state.errorMessage != null
                              ? l.diagnostic(state.errorMessage)
                              : disabledReason!,
                          style: TextStyle(
                            color: state.errorMessage == null
                                ? colors.muted
                                : material.Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    Container(
                      color: colors.inset,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: DefaultTextStyle.merge(
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: colors.muted,
                          fontSize: 12,
                        ),
                        child: Row(
                          children: [
                            Expanded(flex: 3, child: Text(l.commonName)),
                            if (dense) ...[
                              Expanded(flex: 2, child: Text(l.filesType)),
                              Expanded(child: Text(l.filesSize)),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 1,
              child: state.isLoading
                  ? const Center(child: material.CircularProgressIndicator())
                  : entries.isEmpty
                  ? Center(
                      child: SingleChildScrollView(child: Text(l.filesNoItems)),
                    )
                  : ListView.separated(
                      primary: false,
                      itemCount: entries.length,
                      separatorBuilder: (_, _) => const material.Divider(),
                      itemBuilder: (context, index) {
                        final entry = entries[index];
                        final selected = state.selectedPaths.contains(
                          entry.path,
                        );
                        final type = switch (entry.type) {
                          FileEntryType.file => l.filesFile,
                          FileEntryType.directory => l.filesDirectory,
                          FileEntryType.symlink => l.filesSymbolicLink,
                          FileEntryType.other => l.filesOther,
                        };
                        final size = entry.size == null
                            ? '—'
                            : context.formats.bytes(entry.size!);
                        final details = [
                          type,
                          size,
                          if (entry.modifiedAt != null)
                            context.formats.timestamp(entry.modifiedAt!),
                          if (entry.permissions != null)
                            entry.permissions!.octal,
                          if (entry.linkTarget != null) '→ ${entry.linkTarget}',
                        ].join(' · ');
                        return Semantics(
                          selected: selected,
                          child: material.Ink(
                            color: selected ? colors.selection : colors.panel,
                            child: material.InkWell(
                              onTap: onOpenEntry == null
                                  ? null
                                  : () => onOpenEntry!(entry),
                              child: Container(
                                constraints: BoxConstraints(
                                  minHeight: dense ? 37 : 48,
                                ),
                                padding: const EdgeInsets.only(right: 12),
                                child: DefaultTextStyle.merge(
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: colors.ink,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        flex: 3,
                                        child: Row(
                                          children: [
                                            material.Checkbox(
                                              semanticLabel: entry.name,
                                              visualDensity: dense
                                                  ? material
                                                        .VisualDensity
                                                        .compact
                                                  : null,
                                              materialTapTargetSize: dense
                                                  ? material
                                                        .MaterialTapTargetSize
                                                        .shrinkWrap
                                                  : null,
                                              value: selected,
                                              onChanged:
                                                  onToggleSelection == null
                                                  ? null
                                                  : (v) => onToggleSelection!(
                                                      entry,
                                                      v ?? false,
                                                    ),
                                            ),
                                            Icon(
                                              entry.type ==
                                                      FileEntryType.directory
                                                  ? material
                                                        .Icons
                                                        .folder_outlined
                                                  : material
                                                        .Icons
                                                        .insert_drive_file_outlined,
                                              color: colors.accent,
                                              size: 16,
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: material.Tooltip(
                                                message: details,
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(entry.name),
                                                    if (!dense)
                                                      Text(
                                                        details,
                                                        style: TextStyle(
                                                          color: colors.muted,
                                                          fontSize: 12,
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (dense) ...[
                                        Expanded(flex: 2, child: Text(type)),
                                        Expanded(child: Text(size)),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            Container(
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Text(
                l.selectedItems(state.selectedPaths.length),
                style: TextStyle(fontSize: 12, color: colors.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExplorerState {
  _ExplorerState({
    this.currentPath,
    this.listing,
    this.isLoading = false,
    this.errorMessage,
    this.options = const FileListOptions(),
    this.selectedPaths = const <String>{},
    this.history = const <String>[],
    this.historyIndex = -1,
  });

  final String? currentPath;
  final DirectoryListing? listing;
  final bool isLoading;
  final String? errorMessage;
  final FileListOptions options;
  final Set<String> selectedPaths;
  final List<String> history;
  final int historyIndex;

  bool get canGoBack => historyIndex > 0;
  bool get canGoForward =>
      historyIndex >= 0 && historyIndex < history.length - 1;
  String? get backPath => canGoBack ? history[historyIndex - 1] : null;
  String? get forwardPath => canGoForward ? history[historyIndex + 1] : null;

  _ExplorerState copyWith({
    String? currentPath,
    bool clearCurrentPath = false,
    DirectoryListing? listing,
    bool clearListing = false,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    FileListOptions? options,
    Set<String>? selectedPaths,
    List<String>? history,
    int? historyIndex,
  }) {
    return _ExplorerState(
      currentPath: clearCurrentPath ? null : (currentPath ?? this.currentPath),
      listing: clearListing ? null : (listing ?? this.listing),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      options: options ?? this.options,
      selectedPaths: selectedPaths ?? this.selectedPaths,
      history: history ?? this.history,
      historyIndex: historyIndex ?? this.historyIndex,
    );
  }

  _ExplorerState withListing(
    DirectoryListing next, {
    required bool fromHistory,
  }) {
    var nextHistory = history;
    var nextIndex = historyIndex;
    if (fromHistory) {
      if (historyIndex == -1) {
        nextHistory = [next.path];
        nextIndex = 0;
      } else if (history[historyIndex] != next.path) {
        nextHistory = [...history.take(historyIndex + 1), next.path];
        nextIndex = nextHistory.length - 1;
      }
    }
    return _ExplorerState(
      currentPath: next.path,
      listing: next,
      isLoading: false,
      errorMessage: null,
      options: options,
      selectedPaths: const <String>{},
      history: nextHistory,
      historyIndex: nextIndex,
    );
  }
}
