import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' as material;
import 'package:establissh/core/localization/formatters.dart';
import 'package:path/path.dart' as p;

import '../../../../app/providers.dart';
import '../../../../core/ui/adaptive/adaptive_scaffold.dart';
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
  String? _loadedPath;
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
                          onChanged: (value) => setState(() {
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
                            hintText: '/etc/archivo.conf',
                          ),
                        ),
                      ),

                      material.TextButton.icon(
                        onPressed: _isLoading ? null : _openRemoteFile,
                        icon: const material.Icon(material.Icons.folder_open),
                        label: Text(context.l10n.commonOpen),
                      ),
                      material.FilledButton.icon(
                        onPressed:
                            _isSaving || _loadedPath == null || _binaryDetected
                            ? null
                            : _saveRemoteFile,
                        icon: const material.Icon(material.Icons.save),
                        label: Text(context.l10n.commonSave),
                      ),
                    ],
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
                      enabled: !_isLoading && !_binaryDetected,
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

  Future<void> _openRemoteFile() async {
    final sessionId = _selectedSessionId;
    final path = _pathController.text.trim();
    if (sessionId == null || path.isEmpty) return;
    setState(() {
      _isLoading = true;
      _binaryDetected = false;
    });
    try {
      await ref.read(sshSessionManagerProvider).withSftpClient(sessionId, (
        client,
      ) async {
        final attrs = await client.stat(path, followLink: false);
        final bytes = await client.readFileBytes(path);
        final isBinary = bytes.any((value) => value == 0);
        if (isBinary) {
          setState(() {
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
    if (sessionId == null || path == null) return;
    setState(() => _isSaving = true);
    try {
      await ref.read(sshSessionManagerProvider).withSftpClient(sessionId, (
        client,
      ) async {
        final current = await client.stat(path, followLink: false);
        final currentSize = current.size;
        final currentModifiedAt = current.modifyTime?.millisecondsSinceEpoch;
        if (_baseSize != currentSize ||
            _baseModifiedAtMs != currentModifiedAt) {
          throw const _RemoteChanged();
        }

        final bytes = utf8.encode(_textController.text);
        final tmpPath = p.posix.join(
          p.posix.dirname(path),
          '.${p.posix.basename(path)}.establissh.tmp',
        );
        await client.writeFileBytes(tmpPath, Uint8List.fromList(bytes));
        await client.rename(tmpPath, path);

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
