import 'dart:async';
import 'dart:convert';

import 'package:xterm3/xterm.dart';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' as material;
import 'package:establissh/core/localization/formatters.dart';

import '../../../../app/providers.dart';
import '../../../../core/ui/adaptive/adaptive_scaffold.dart';
import '../../../../core/ui/adaptive/workspace.dart';
import '../../../../core/ui/adaptive/notice.dart';
import '../../../sessions/domain/entities/ssh_session.dart';
import '../../../sessions/domain/services/ssh_connection_factory.dart';

class GuardedTerminal extends Terminal {
  GuardedTerminal(this.confirm);
  final Future<bool> Function(String) confirm;

  @override
  void paste(String text) async {
    if (text.contains(RegExp(r'[\r\n]')) && !await confirm(text)) return;
    super.paste(text);
  }
}

class TerminalPage extends ConsumerStatefulWidget {
  const TerminalPage({super.key});

  @override
  ConsumerState<TerminalPage> createState() => _TerminalPageState();
}

class _TerminalPageState extends ConsumerState<TerminalPage> {
  String? _selectedSessionId;
  bool _opening = false;
  late final _terminal =
      GuardedTerminal((value) async {
          final channel = _shell;
          final accepted = await material.showDialog<bool>(
            context: context,
            builder: (dialog) => material.AlertDialog(
              title: Text(context.l10n.terminalPasteConfirm),
              content: SingleChildScrollView(
                child: Text(
                  value.replaceAll('\r', '␍').replaceAll('\n', '↵\n'),
                ),
              ),
              actions: [
                material.TextButton(
                  onPressed: () => Navigator.pop(dialog, false),
                  child: Text(context.l10n.commonCancel),
                ),
                material.TextButton(
                  onPressed: () => Navigator.pop(dialog, true),
                  child: Text(context.l10n.commonSend),
                ),
              ],
            ),
          );
          return mounted && accepted == true && channel == _shell;
        })
        ..onResize = (w, h, _, _) {
          _shell?.resize(columns: w, rows: h);
        }
        ..onOutput = (data) => _shell?.stdin.add(utf8.encode(data));

  SshShellSession? _shell;
  StreamSubscription<String>? _stdoutSub;
  StreamSubscription<String>? _stderrSub;

  bool _isConnected = false;

  @override
  void dispose() {
    _stdoutSub?.cancel();
    _stderrSub?.cancel();
    _shell?.close();
    _shell = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final platform = ref.watch(appPlatformProvider);
    final sessionsAsync = ref.watch(sshSessionsProvider);
    return AdaptiveScaffold(
      platform: platform,
      title: context.l10n.terminalSshTerminal,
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
                            onChanged: _isConnected || _opening
                                ? null
                                : (value) => setState(() {
                                    _selectedSessionId = value;
                                  }),
                          ),
                        ),

                        material.TextButton.icon(
                          onPressed: _isConnected || _opening
                              ? null
                              : _openShell,
                          icon: const material.Icon(material.Icons.play_arrow),
                          label: Text(context.l10n.commonOpen),
                        ),
                        material.TextButton.icon(
                          onPressed: _isConnected ? _closeShell : null,
                          icon: const material.Icon(material.Icons.stop),
                          label: Text(context.l10n.terminalClose),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Semantics(
                      label: context.l10n.terminalInput,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: ColoredBox(
                          color: const Color(0xff091421),
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: TerminalView(
                              _terminal,
                              readOnly: !_isConnected,
                            ),
                          ),
                        ),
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

  Future<void> _openShell() async {
    final sessionId = _selectedSessionId;
    if (sessionId == null || _opening) return;
    setState(() => _opening = true);
    try {
      final shell = await ref
          .read(sshSessionManagerProvider)
          .openShellSession(sessionId);
      if (!mounted || _selectedSessionId != sessionId) {
        shell.close();
        return;
      }
      _shell = shell;
      shell.resize(columns: _terminal.viewWidth, rows: _terminal.viewHeight);
      _isConnected = true;
      _terminal.write('\x1bc\x1b[3J');
      _stdoutSub = shell.stdout
          .cast<List<int>>()
          .transform(const Utf8Decoder(allowMalformed: true))
          .listen(
            (data) {
              if (_shell == shell) _terminal.write(data);
            },
            onError: (Object _) {
              if (_shell == shell) _closeShell();
            },
          );
      _stderrSub = shell.stderr
          .cast<List<int>>()
          .transform(const Utf8Decoder(allowMalformed: true))
          .listen(
            (data) {
              if (_shell == shell) _terminal.write(data);
            },
            onError: (Object _) {
              if (_shell == shell) _closeShell();
            },
          );
      void ended() {
        if (mounted && shell == _shell) _closeShell();
      }

      shell.done.then((_) => ended(), onError: (Object _) => ended());
    } catch (_) {
      if (mounted) {
        _closeShell();
        showNotice(context, (l) => l.errorTerminal);
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<void> _closeShell() async {
    _stdoutSub?.cancel();
    _stderrSub?.cancel();
    _stdoutSub = null;
    _stderrSub = null;
    _shell?.close();
    _shell = null;
    setState(() {
      _isConnected = false;
    });
  }
}
