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
          padding: const EdgeInsets.all(12),
          child: sessionsAsync.when(
            data: (sessions) {
              _ensureSelectedSession(sessions);
              final connected = sessions
                  .where((s) => s.state == SshSessionState.connected)
                  .toList(growable: false);
              final bookmarks =
                  bookmarksAsync.asData?.value ?? const <FileBookmark>[];
              final compact = MediaQuery.sizeOf(context).width < 960;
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
              return Column(
                children: [
                  Flexible(
                    flex: 2,
                    fit: FlexFit.loose,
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
                    flex: 3,
                    child: compact
                        ? IndexedStack(
                            index: _showRemote ? 1 : 0,
                            children: [local, remote],
                          )
                        : Row(
                            children: [
                              Expanded(child: local),
                              const SizedBox(width: 12),
                              Expanded(child: remote),
                            ],
                          ),
                  ),
                ],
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
    return Wrap(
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
              labelText: context.l10n.filesSshSessionForRemotePanel,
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

        material.TextButton.icon(
          onPressed:
              connectedSessions.isEmpty ||
                  _local.selectedPaths.isEmpty ||
                  _remote.currentPath == null
              ? null
              : () => _queueUploads(selectedSession: selectedSession),
          icon: const material.Icon(material.Icons.upload_file),
          label: Text(context.l10n.filesUploadSelection),
        ),

        material.TextButton.icon(
          onPressed:
              connectedSessions.isEmpty ||
                  _remote.selectedPaths.isEmpty ||
                  _local.currentPath == null
              ? null
              : () => _queueDownloads(selectedSession: selectedSession),
          icon: const material.Icon(material.Icons.download),
          label: Text(context.l10n.filesDownloadSelection),
        ),

        material.TextButton.icon(
          onPressed: () => context.go('/transfers'),
          icon: const material.Icon(material.Icons.sync_alt),
          label: Text(context.l10n.filesViewQueue),
        ),

        material.TextButton.icon(
          onPressed: _pickLocalDirectory,
          icon: const material.Icon(material.Icons.folder_open),
          label: Text(context.l10n.filesSelectLocalFolder),
        ),
      ],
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
    return material.Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              flex: 3,
              fit: FlexFit.loose,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        material.IconButton(
                          onPressed: onBack,
                          icon: const material.Icon(material.Icons.arrow_back),
                          tooltip: context.l10n.filesBack,
                        ),
                        material.IconButton(
                          onPressed: onForward,
                          icon: const material.Icon(
                            material.Icons.arrow_forward,
                          ),
                          tooltip: context.l10n.filesForward,
                        ),
                        material.IconButton(
                          onPressed: onUp,
                          icon: const material.Icon(
                            material.Icons.arrow_upward,
                          ),
                          tooltip: context.l10n.filesParentFolder,
                        ),
                        material.IconButton(
                          onPressed: onRefresh,
                          icon: const material.Icon(material.Icons.refresh),
                          tooltip: context.l10n.filesRefresh,
                        ),
                        SizedBox(
                          width: 200,
                          child: Text(
                            state.currentPath ?? context.l10n.filesNoDirectory,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: 200,
                          child: material.TextField(
                            controller: searchController,
                            enabled: onSearchChanged != null,
                            onChanged: onSearchChanged,
                            decoration: material.InputDecoration(
                              labelText: context.l10n.filesFilterByName,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        material.DropdownButton<FileSortField>(
                          value: state.options.sortField,
                          items: [
                            material.DropdownMenuItem(
                              value: FileSortField.name,
                              child: Text(context.l10n.commonName),
                            ),
                            material.DropdownMenuItem(
                              value: FileSortField.size,
                              child: Text(context.l10n.filesSize),
                            ),
                            material.DropdownMenuItem(
                              value: FileSortField.modifiedAt,
                              child: Text(context.l10n.filesDate),
                            ),
                            material.DropdownMenuItem(
                              value: FileSortField.type,
                              child: Text(context.l10n.filesType),
                            ),
                          ],
                          onChanged: onSortChanged == null
                              ? null
                              : (value) {
                                  if (value != null) onSortChanged!(value);
                                },
                        ),
                        material.IconButton(
                          onPressed: onToggleAscending,
                          icon: material.Icon(
                            state.options.ascending
                                ? material.Icons.arrow_upward
                                : material.Icons.arrow_downward,
                          ),
                          tooltip: context.l10n.filesReverseOrder,
                        ),
                      ],
                    ),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        material.Switch(
                          value: state.options.showHidden,
                          onChanged: onToggleHidden,
                        ),
                        Text(context.l10n.filesShowHiddenFiles),

                        material.TextButton.icon(
                          onPressed: onAddBookmark,
                          icon: const material.Icon(
                            material.Icons.bookmark_add,
                          ),
                          label: Text(context.l10n.filesBookmarkPath),
                        ),
                        material.PopupMenuButton<FileBookmark>(
                          enabled:
                              onOpenBookmark != null && bookmarks.isNotEmpty,
                          itemBuilder: (context) => bookmarks
                              .map(
                                (bookmark) =>
                                    material.PopupMenuItem<FileBookmark>(
                                      value: bookmark,
                                      child: Text(bookmark.label),
                                    ),
                              )
                              .toList(growable: false),
                          onSelected: (bookmark) =>
                              onOpenBookmark?.call(bookmark),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Icon(material.Icons.bookmarks),
                          ),
                        ),
                      ],
                    ),
                    if (disabledReason != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(disabledReason!),
                      ),
                    if (state.errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          context.l10n.diagnostic(state.errorMessage),
                          style: const TextStyle(color: material.Colors.red),
                        ),
                      ),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        material.TextButton(
                          onPressed: onCreateFolder,
                          child: Text(context.l10n.filesNewFolder),
                        ),
                        material.TextButton(
                          onPressed: onRename,
                          child: Text(context.l10n.filesRename),
                        ),
                        material.TextButton(
                          onPressed: onMove,
                          child: Text(context.l10n.filesMove),
                        ),
                        material.TextButton(
                          onPressed: onDelete,
                          child: Text(context.l10n.commonDelete),
                        ),
                        material.TextButton(
                          onPressed: onEditPermissions,
                          child: Text(context.l10n.filesPermissions),
                        ),

                        Text(
                          context.l10n.selectedItems(
                            state.selectedPaths.length,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
            Expanded(
              child: state.isLoading
                  ? const Center(child: material.CircularProgressIndicator())
                  : entries.isEmpty
                  ? Center(child: Text(context.l10n.filesNoItems))
                  : material.ListView.builder(
                      itemCount: entries.length,
                      itemBuilder: (context, index) {
                        final entry = entries[index];
                        final selected = state.selectedPaths.contains(
                          entry.path,
                        );
                        return material.ListTile(
                          onTap: onOpenEntry == null
                              ? null
                              : () => onOpenEntry!(entry),
                          leading: material.Checkbox(
                            value: selected,
                            onChanged: onToggleSelection == null
                                ? null
                                : (value) =>
                                      onToggleSelection!(entry, value ?? false),
                          ),
                          title: Text(entry.name),
                          subtitle: Text(
                            '${switch (entry.type) {
                              FileEntryType.file => context.l10n.filesFile,
                              FileEntryType.directory => context.l10n.filesDirectory,
                              FileEntryType.symlink => context.l10n.filesSymbolicLink,
                              FileEntryType.other => context.l10n.filesOther,
                            }} · '
                            '${entry.size == null ? '-' : context.formats.bytes(entry.size!)}'
                            '${entry.permissions == null ? '' : ' · ${entry.permissions!.octal}'}'
                            '${entry.linkTarget == null ? '' : '\n→ ${entry.linkTarget}'}',
                          ),
                          isThreeLine: entry.linkTarget != null,
                          trailing: Text(
                            entry.modifiedAt == null
                                ? '-'
                                : context.formats.timestamp(entry.modifiedAt!),
                          ),
                        );
                      },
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
