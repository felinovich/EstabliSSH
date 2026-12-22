import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' as material;
import 'package:establissh/core/localization/formatters.dart';

import '../../../../app/providers.dart';
import '../../../../core/ui/adaptive/adaptive_scaffold.dart';
import '../../../../core/ui/adaptive/notice.dart';
import '../../../sessions/domain/entities/ssh_session.dart';
import '../../../sessions/domain/services/ssh_connection_factory.dart';

class TerminalPage extends ConsumerStatefulWidget {
  const TerminalPage({super.key});

  @override
  ConsumerState<TerminalPage> createState() => _TerminalPageState();
}

class _TerminalPageState extends ConsumerState<TerminalPage> {
  String? _selectedSessionId;
  final _inputController = TextEditingController();
  final _outputController = ScrollController();
  SshShellSession? _shell;
  StreamSubscription<String>? _stdoutSub;
  StreamSubscription<String>? _stderrSub;
  final _buffer = StringBuffer();
  bool _isConnected = false;

  @override
  void dispose() {
    _stdoutSub?.cancel();
    _stderrSub?.cancel();
    _shell?.close();
    _inputController.dispose();
    _outputController.dispose();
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

                      material.TextButton.icon(
                        onPressed: _isConnected ? null : _openShell,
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
                  const SizedBox(height: 12),
                  Expanded(
                    child: material.Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      color: const Color(0xFF111827),
                      child: SingleChildScrollView(
                        controller: _outputController,
                        child: Text(
                          _buffer.toString(),
                          style: const TextStyle(
                            color: Color(0xFFE5E7EB),
                            fontFamily: 'monospace',
                            height: 1.3,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: material.TextField(
                          controller: _inputController,
                          enabled: _isConnected,
                          decoration: material.InputDecoration(
                            labelText: context.l10n.terminalInput,
                            hintText: context.l10n.terminalInputHint,
                          ),
                          onSubmitted: (_) => _sendInput(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      material.FilledButton(
                        onPressed: _isConnected ? _sendInput : null,
                        child: Text(context.l10n.commonSend),
                      ),
                    ],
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
    if (sessionId == null) return;
    try {
      final shell = await ref
          .read(sshSessionManagerProvider)
          .openShellSession(sessionId);
      _shell = shell;
      _isConnected = true;
      _buffer.clear();
      _stdoutSub = shell.stdout
          .cast<List<int>>()
          .transform(const Utf8Decoder(allowMalformed: true))
          .listen(_appendChunk);
      _stderrSub = shell.stderr
          .cast<List<int>>()
          .transform(const Utf8Decoder(allowMalformed: true))
          .listen(_appendChunk);
      shell.done.then((_) {
        if (!mounted) return;
        setState(() {
          _isConnected = false;
        });
      });
      if (mounted) setState(() {});
    } catch (error) {
      if (mounted) showNotice(context, (l) => l.errorTerminal);
    }
  }

  void _appendChunk(String chunk) {
    _buffer.write(chunk);
    if (!mounted) return;
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_outputController.hasClients) return;
      _outputController.jumpTo(_outputController.position.maxScrollExtent);
    });
  }

  void _sendInput() {
    final shell = _shell;
    if (shell == null) return;
    final value = _inputController.text;
    if (value.isEmpty) return;
    shell.stdin.add(Uint8List.fromList(utf8.encode('$value\n')));
    _inputController.clear();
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
