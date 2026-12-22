import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' as material;
import 'package:establissh/core/localization/formatters.dart';

import '../../../../app/providers.dart';
import '../../../../core/ui/adaptive/adaptive_scaffold.dart';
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
                return Center(
                  child: Text(context.l10n.transferNoTransfersRecorded),
                );
              }
              return material.ListView.separated(
                itemCount: items.length + 1,
                separatorBuilder: (_, _) => const material.Divider(),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Text(
                      context.l10n.pendingTransfers(
                        items
                            .where(
                              (task) => task.state == TransferState.pending,
                            )
                            .length,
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

                  return material.ListTile(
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
                            task.errorCode == 'permission_denied'
                                ? context.l10n.errorPermissionDenied
                                : context.l10n.errorTransfer,
                            style: const TextStyle(color: material.Colors.red),
                          ),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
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
