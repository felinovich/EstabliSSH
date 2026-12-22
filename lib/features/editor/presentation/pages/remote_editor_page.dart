import 'dart:convert';
import 'dart:typed_data';

import '../../../../core/utils/opaque_id.dart';
import '../../../sessions/domain/services/ssh_connection_factory.dart';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' as material;
import 'package:establissh/core/localization/formatters.dart';
import 'package:path/path.dart' as p;

import '../../../../app/providers.dart';
import '../../../../core/ui/adaptive/adaptive_scaffold.dart';
import '../../../../core/ui/adaptive/workspace.dart';
import '../../../../core/ui/adaptive/notice.dart';
import '../../../sessions/domain/entities/ssh_session.dart';

class _RemoteChanged implements Exception {
  const _RemoteChanged();
}

class RemoteEditorPage extends ConsumerStatefulWidget {
  const RemoteEditorPage({super.key});

  @override
  ConsumerState<RemoteEditorPage> createState() => _RemoteEditorPageState();
}

class _RemoteEditorPageState extends ConsumerState<RemoteEditorPage> {
  String? _selectedSessionId;
  final _pathController = TextEditingController();
  final _textController = TextEditingController();
  String? _loadedSession;
  String? _loadedPath;
  String? _original;
  static const _limit = int.fromEnvironment(
    'EDITOR_MAX_BYTES',
    defaultValue: 2097152,
  );

  Future<Uint8List> _read(
    SshSftpClient client,
    String path,
    SshSftpAttributes attrs,
  ) async {
    final size = attrs.size;
    if (attrs.type != SshSftpEntryType.file ||
        size == null ||
        size < 0 ||
        size > _limit) {
      throw const _RemoteChanged();
    }
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in client.readFileStream(path, length: size + 1)) {
      if (bytes.length + chunk.length > size) throw const _RemoteChanged();
      bytes.add(chunk);
    }
    if (bytes.length != size) throw const _RemoteChanged();
    return bytes.takeBytes();
  }

  int? _baseSize;
  int? _baseModifiedAtMs;
  bool _isLoading = false;
  bool _isSaving = false;
  bool _binaryDetected = false;

  @override
  void dispose() {
    _pathController.dispose();
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final platform = ref.watch(appPlatformProvider);
    final sessionsAsync = ref.watch(sshSessionsProvider);
    return AdaptiveScaffold(
      platform: platform,
      title: context.l10n.navRemoteEditor,
      beforeLeave: _confirmLeave,
      child: material.Material(
        color: material.Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: sessionsAsync.when(
            data: (sessions) {
              final connected = sessions
                  .where((s) => s.state == SshSessionState.connected)
                  .toList(growable: false);
              if (connected.isNotEmpty &&
                  !connected.any((s) => s.id == _selectedSessionId)) {
                _selectedSessionId = connected.first.id;
              }
              return Column(
                children: [
                  WorkspaceToolbar(
                    child: Wrap(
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
                              labelText: context.l10n.commonSshSession,
                            ),
                            items: connected
                                .map(
                                  (session) => material.DropdownMenuItem(
                                    value: session.id,
                                    child: Text(
                                      '${session.profileAlias} · ${session.username}@${session.host}:${session.port}',
                                    ),
                                  ),
                                )
                                .toList(growable: false),
                            onChanged: _isLoading || _isSaving
                                ? null
                                : (value) => setState(() {
                                    _selectedSessionId = value;
                                  }),
                          ),
                        ),

                        SizedBox(
                          width: 300,
                          child: material.TextField(
                            controller: _pathController,
                            decoration: material.InputDecoration(
                              labelText: context.l10n.editorRemotePath,
                              hintText: '/etc/config',
                            ),
                          ),
                        ),

                        material.TextButton.icon(
                          onPressed: _isSaving || _isLoading
                              ? null
                              : _openRemoteFile,
                          icon: const material.Icon(material.Icons.folder_open),
                          label: Text(context.l10n.commonOpen),
                        ),
                        material.FilledButton.icon(
                          onPressed:
                              _isLoading ||
                                  _loadedSession != _selectedSessionId ||
                                  _isSaving ||
                                  _loadedPath == null ||
                                  _binaryDetected
                              ? null
                              : _saveRemoteFile,
                          icon: const material.Icon(material.Icons.save),
                          label: Text(context.l10n.commonSave),
                        ),
                      ],
                    ),
                  ),
                  if (_binaryDetected)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          context.l10n.editorBinary,
                          style: TextStyle(color: material.Colors.red),
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: material.TextField(
                      controller: _textController,
                      style: const TextStyle(
                        fontFamily: "monospace",
                        fontSize: 14,
                        height: 1.5,
                      ),
                      enabled:
                          !_isSaving &&
                          !_isLoading &&
                          !_binaryDetected &&
                          _loadedPath != null,
                      expands: true,
                      maxLines: null,
                      minLines: null,
                      decoration: material.InputDecoration(
                        hintText: _isLoading
                            ? context.l10n.editorLoading
                            : context.l10n.editorRemoteContent,
                        border: const material.OutlineInputBorder(),
                      ),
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

  Future<bool> _confirmLeave({String? opening}) async {
    if (_isSaving) return false;
    if (_original == null || _original == _textController.text) return true;
    return await material.showDialog<bool>(
          context: context,
          builder: (dialog) => material.AlertDialog(
            scrollable: true,
            title: Text(context.l10n.editorDiscardConfirm),
            content: Text(opening ?? _loadedPath ?? ''),
            actions: [
              material.TextButton(
                autofocus: true,
                onPressed: () => Navigator.pop(dialog, false),
                child: Text(context.l10n.commonCancel),
              ),
              material.TextButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: Text(
                  opening == null
                      ? context.l10n.commonOk
                      : context.l10n.commonOpen,
                ),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _openRemoteFile() async {
    final sessionId = _selectedSessionId;
    final path = _pathController.text.trim();
    if (sessionId == null || path.isEmpty) return;
    if (!await _confirmLeave(opening: path) || !mounted) return;
    setState(() {
      _isLoading = true;
    });
    try {
      await ref.read(sshSessionManagerProvider).withSftpClient(sessionId, (
        client,
      ) async {
        final attrs = await client.stat(path, followLink: false);
        final bytes = await _read(client, path, attrs);
        if (!mounted) return;
        final isBinary = bytes.any((value) => value == 0);
        if (isBinary) {
          setState(() {
            _original = null;
            _loadedSession = null;
            _binaryDetected = true;
            _loadedPath = path;
            _baseSize = attrs.size;
            _baseModifiedAtMs = attrs.modifyTime?.millisecondsSinceEpoch;
            _textController.text = '';
          });
          return;
        }
        final text = utf8.decode(bytes, allowMalformed: false);
        setState(() {
          _loadedPath = path;
          _baseSize = attrs.size;
          _baseModifiedAtMs = attrs.modifyTime?.millisecondsSinceEpoch;
          _binaryDetected = false;
          _loadedSession = sessionId;
          _original = text;
          _textController.text = text;
        });
      });
    } catch (error) {
      if (mounted) showNotice(context, (l) => l.errorOpenFile);
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _saveRemoteFile() async {
    final sessionId = _selectedSessionId;
    final path = _loadedPath;
    if (sessionId == null || sessionId != _loadedSession || path == null) {
      return;
    }
    setState(() => _isSaving = true);
    try {
      await ref.read(sshSessionManagerProvider).withSftpClient(sessionId, (
        client,
      ) async {
        final value = _textController.text;
        final bytes = utf8.encode(value);
        if (bytes.length > _limit) throw const _RemoteChanged();
        final current = await client.stat(path, followLink: false);
        final mode = current.permissions?.mode;
        if (mode == null || (mode & 0xe00) != 0) throw const _RemoteChanged();
        Future<void> check(SshSftpAttributes attrs) async {
          if (_baseSize != attrs.size ||
              _baseModifiedAtMs != attrs.modifyTime?.millisecondsSinceEpoch ||
              attrs.permissions?.mode != mode ||
              utf8.decode(await _read(client, path, attrs)) != _original) {
            throw const _RemoteChanged();
          }
        }

        await check(current);
        final tmpPath = p.posix.join(
          p.posix.dirname(path),
          '.${newOpaqueId("establissh")}.tmp',
        );
        await client.writeFileBytes(tmpPath, bytes, exclusive: true);
        try {
          await client.setPermissions(tmpPath, mode & 0x1ff);
          final temp = await client.stat(tmpPath, followLink: false);
          if (utf8.decode(await _read(client, tmpPath, temp)) != value) {
            throw const _RemoteChanged();
          }
          await check(await client.stat(path, followLink: false));
          if (!mounted || _selectedSessionId != sessionId) {
            throw const _RemoteChanged();
          }
          await client.rename(tmpPath, path);
          _original = value;
        } catch (_) {
          try {
            await client.removeFile(tmpPath);
          } catch (_) {}
          rethrow;
        }
        final updated = await client.stat(path, followLink: false);
        _baseSize = updated.size;
        _baseModifiedAtMs = updated.modifyTime?.millisecondsSinceEpoch;
      });
      if (mounted) showNotice(context, (l) => l.editorFileSaved);
    } catch (error) {
      if (mounted) {
        showNotice(
          context,
          (l) => error is _RemoteChanged ? l.editorRemoteChanged : l.errorSave,
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}
