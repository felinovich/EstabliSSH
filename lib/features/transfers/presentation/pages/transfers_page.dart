import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' as material;
import 'package:establissh/core/localization/formatters.dart';

import '../../../../app/providers.dart';
import '../../../../core/ui/adaptive/adaptive_scaffold.dart';
import '../../../../core/ui/adaptive/workspace.dart';
import '../../../sessions/domain/entities/ssh_session.dart';
import '../../domain/entities/transfer_task.dart';

class TransfersPage extends ConsumerWidget {
  const TransfersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final platform = ref.watch(appPlatformProvider);
    final tasks = ref.watch(transferTasksProvider);
    final sessions =
        ref.watch(sshSessionsProvider).asData?.value ?? const <SshSession>[];

    return AdaptiveScaffold(
      platform: platform,
      title: context.l10n.navTransfers,
      child: material.Material(
        color: material.Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: tasks.when(
            data: (items) {
              if (items.isEmpty) {
                return WorkspaceEmpty(
                  material.Icons.swap_vert,
                  context.l10n.transferNoTransfersRecorded,
                );
              }
              return material.ListView.separated(
                itemCount: items.length + 1,
                separatorBuilder: (_, _) => const material.Divider(),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    int count(TransferState state) =>
                        items.where((task) => task.state == state).length;
                    final l = context.l10n;
                    final colors = WorkspaceColors.of(context);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          for (final stat in [
                            (
                              material.Icons.schedule,
                              l.pendingTransfers(count(TransferState.pending)),
                            ),
                            (
                              material.Icons.swap_vert,
                              '${l.transferInProgress} · ${context.formats.integer(count(TransferState.running))}',
                            ),
                            (
                              material.Icons.check_circle_outline,
                              '${l.transferCompleted} · ${context.formats.integer(count(TransferState.completed))}',
                            ),
                            (
                              material.Icons.info_outline,
                              '${l.transferNeedsAttention} · ${context.formats.integer(count(TransferState.attention))}',
                            ),
                          ])
                            Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 10,
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: colors.inset,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(stat.$1, size: 16, color: colors.accent),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      stat.$2,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: colors.ink,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    );
                  }
                  final task = items[index - 1];
                  final total = task.totalBytes;
                  final progress = (total == null || total <= 0)
                      ? null
                      : (task.confirmedBytes / total).clamp(0, 1).toDouble();
                  final subtitle = StringBuffer()
                    ..writeln(
                      '${task.direction == TransferDirection.upload ? context.l10n.transferUpload : context.l10n.transferDownload} · ${switch (task.state) {
                        TransferState.pending => context.l10n.commonPending,
                        TransferState.preparing => context.l10n.transferPreparing,
                        TransferState.running => context.l10n.transferInProgress,
                        TransferState.paused => context.l10n.transferPaused,
                        TransferState.attention => context.l10n.transferNeedsAttention,
                        TransferState.cancelling => context.l10n.transferCancelling,
                        TransferState.failed => context.l10n.commonFailed,
                        TransferState.completed => context.l10n.transferCompleted,
                        TransferState.skipped => context.l10n.transferSkipped,
                        TransferState.cancelled => context.l10n.transferCancelled,
                      }}',
                    )
                    ..writeln(
                      '${context.l10n.commonLocal}: ${task.localLocation}',
                    )
                    ..write('${context.l10n.commonRemote}: ${task.remotePath}');

                  return WorkspaceRow(
                    icon: task.direction == TransferDirection.upload
                        ? material.Icons.upload
                        : material.Icons.download,
                    title: Text(
                      '${context.l10n.transferBatch} ${task.batchId.substring(0, 8)}',
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(subtitle.toString()),
                        const SizedBox(height: 8),
                        material.LinearProgressIndicator(
                          value: progress,
                          semanticsLabel: context.l10n.navTransfers,
                          semanticsValue: progress == null
                              ? null
                              : context.formats.percent(progress),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          total == null
                              ? context.formats.bytes(task.confirmedBytes)
                              : '${context.formats.integer(task.confirmedBytes)} / ${context.formats.bytes(total)}',
                        ),
                        if (task.errorCode != null)
                          Text(
                            task.errorCode == 'conflict'
                                ? context.l10n.syncConflict
                                : task.errorCode == 'permission_denied'
                                ? context.l10n.errorPermissionDenied
                                : context.l10n.errorTransfer,
                            style: TextStyle(
                              color: material.Theme.of(context)
                                  .colorScheme
                                  .error,
                            ),
                          ),
                      ],
                    ),
                    trailing: Wrap(
                      children: [
                        if (task.state == TransferState.running ||
                            task.state == TransferState.preparing ||
                            task.state == TransferState.pending)
                          material.TextButton(
                            onPressed: () => ref
                                .read(transferQueueManagerProvider)
                                .cancel(task.id),
                            child: Text(context.l10n.commonCancel),
                          ),
                        if (task.state == TransferState.failed ||
                            task.state == TransferState.cancelled)
                          material.TextButton(
                            onPressed: () {
                              final candidates = sessions
                                  .where(
                                    (item) =>
                                        item.profileId == task.profileId &&
                                        item.state == SshSessionState.connected,
                                  )
                                  .toList(growable: false);
                              final session = candidates.isEmpty
                                  ? null
                                  : candidates.first;
                              if (session == null) return;
                              ref
                                  .read(transferQueueManagerProvider)
                                  .retry(task.id, sessionId: session.id);
                            },
                            child: Text(context.l10n.transferRetry),
                          ),
                      ],
                    ),
                  );
                },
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
}
