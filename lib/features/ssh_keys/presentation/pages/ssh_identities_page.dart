import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' as material;
import 'package:establissh/core/localization/diagnostics.dart';
import 'package:establissh/core/localization/formatters.dart';

import '../../../../app/providers.dart';
import '../../../../core/ui/adaptive/adaptive_scaffold.dart';
import '../../../../core/ui/adaptive/workspace.dart';
import '../../application/services/ssh_identity_service.dart';
import '../../domain/entities/ssh_identity.dart';

class SshIdentitiesPage extends ConsumerWidget {
  const SshIdentitiesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final platform = ref.watch(appPlatformProvider);
    final identities = ref.watch(sshIdentitiesProvider);

    return AdaptiveScaffold(
      platform: platform,
      title: context.l10n.navSshIdentities,
      child: material.Material(
        color: material.Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              material.FilledButton.icon(
                onPressed: () => _importIdentity(context, ref),
                icon: const material.Icon(material.Icons.upload_file),
                label: Text(context.l10n.keysImportPrivateKey),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: identities.when(
                  data: (items) {
                    if (items.isEmpty) {
                      return WorkspaceEmpty(
                        material.Icons.key_outlined,
                        context.l10n.keysNoSshIdentitiesRegistered,
                      );
                    }
                    return material.ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const material.Divider(),
                      itemBuilder: (context, index) {
                        final identity = items[index];
                        return WorkspaceRow(
                          icon: material.Icons.key,
                          title: Text(identity.label),
                          subtitle: Text(
                            '${identity.algorithm} · ${identity.fingerprint}',
                          ),
                          trailing: Wrap(
                            children: [
                              material.IconButton(
                                tooltip: context.l10n.filesRename,
                                onPressed: () =>
                                    _renameIdentity(context, ref, identity),
                                icon: const material.Icon(material.Icons.edit),
                              ),
                              material.IconButton(
                                tooltip: context.l10n.commonDelete,
                                onPressed: () =>
                                    _deleteIdentity(context, ref, identity),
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
                  loading: () =>
                      const Center(child: material.CircularProgressIndicator()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _importIdentity(BuildContext context, WidgetRef ref) async {
    final result = await FilePicker.platform.pickFiles(
      dialogTitle: context.l10n.keysSelectPrivateSshKey,
      withData: false,
      allowMultiple: false,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.single;
    final path = file.path;
    if (path == null) return;

    final pem = await File(path).readAsString();
    if (!context.mounted) return;
    await material.showDialog<void>(
      context: context,
      builder: (context) => _ImportIdentityDialog(
        pem: pem,
        onSubmit:
            ({
              required String label,
              String? passphrase,
              required bool rememberPassphrase,
            }) async {
              await ref
                  .read(sshIdentityServiceProvider)
                  .importFromPem(
                    label: label,
                    pem: pem,
                    passphrase: passphrase,
                    rememberPassphrase: rememberPassphrase,
                  );
            },
      ),
    );
  }

  Future<void> _renameIdentity(
    BuildContext context,
    WidgetRef ref,
    SshIdentity identity,
  ) async {
    final controller = TextEditingController(text: identity.label);
    final result = await material.showDialog<bool>(
      context: context,
      builder: (context) => material.AlertDialog(
        title: Text(context.l10n.keysRenameIdentity),
        content: material.TextField(
          controller: controller,
          decoration: material.InputDecoration(
            labelText: context.l10n.commonName,
          ),
        ),
        actions: [
          material.TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.commonCancel),
          ),
          material.FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.commonSave),
          ),
        ],
      ),
    );
    if (result == true) {
      await ref
          .read(sshIdentityServiceProvider)
          .rename(identityId: identity.id, label: controller.text);
    }
  }

  Future<void> _deleteIdentity(
    BuildContext context,
    WidgetRef ref,
    SshIdentity identity,
  ) async {
    final shouldDelete = await material.showDialog<bool>(
      context: context,
      builder: (context) => material.AlertDialog(
        title: Text(context.l10n.keysDeleteIdentity),
        content: Text(context.l10n.deleteNamed(identity.label)),
        actions: [
          material.TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.commonCancel),
          ),
          material.FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.commonDelete),
          ),
        ],
      ),
    );
    if (shouldDelete == true) {
      await ref.read(sshIdentityServiceProvider).delete(identity.id);
    }
  }
}

class _ImportIdentityDialog extends StatefulWidget {
  const _ImportIdentityDialog({required this.pem, required this.onSubmit});

  final String pem;
  final Future<void> Function({
    required String label,
    String? passphrase,
    required bool rememberPassphrase,
  })
  onSubmit;

  @override
  State<_ImportIdentityDialog> createState() => _ImportIdentityDialogState();
}

class _ImportIdentityDialogState extends State<_ImportIdentityDialog> {
  final _labelController = TextEditingController();
  final _passphraseController = TextEditingController();
  bool _rememberPassphrase = false;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void dispose() {
    _labelController.dispose();
    _passphraseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return material.AlertDialog(
      title: Text(context.l10n.keysImportSshIdentity),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            material.TextField(
              controller: _labelController,
              decoration: material.InputDecoration(
                labelText: context.l10n.keysIdentityName,
              ),
            ),
            const SizedBox(height: 12),
            material.TextField(
              controller: _passphraseController,
              decoration: material.InputDecoration(
                labelText: context.l10n.keysPassphraseIfApplicable,
              ),
              obscureText: true,
            ),
            material.CheckboxListTile(
              value: _rememberPassphrase,
              onChanged: (value) =>
                  setState(() => _rememberPassphrase = value ?? false),
              title: Text(context.l10n.keysRememberPassphrase),
              controlAffinity: material.ListTileControlAffinity.leading,
            ),
            if (_errorMessage != null)
              Text(
                context.l10n.diagnostic(_errorMessage!),
                style: const TextStyle(color: material.Colors.red),
              ),
          ],
        ),
      ),
      actions: [
        material.TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: Text(context.l10n.commonCancel),
        ),
        material.FilledButton(
          onPressed: _isSaving ? null : _submit,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: material.CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(context.l10n.keysImport),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await widget.onSubmit(
        label: _labelController.text,
        passphrase: _passphraseController.text.isEmpty
            ? null
            : _passphraseController.text,
        rememberPassphrase: _rememberPassphrase,
      );
      if (mounted) Navigator.of(context).pop();
    } on SshIdentityException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } catch (error) {
      if (mounted) setState(() => _errorMessage = 'import_failed');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}
