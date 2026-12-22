import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as material;

import '../../localization/formatters.dart';
import '../../../l10n/app_localizations.dart';

typedef LocalizedMessage = String Function(AppLocalizations strings);

void showNotice(BuildContext context, LocalizedMessage message) {
  final messenger = material.ScaffoldMessenger.maybeOf(context);
  if (messenger != null && material.Scaffold.maybeOf(context) != null) {
    messenger.showSnackBar(
      material.SnackBar(
        content: Builder(builder: (context) => Text(message(context.l10n))),
      ),
    );
    return;
  }
  material.showDialog<void>(
    context: context,
    builder: (context) => material.AlertDialog(
      scrollable: true,
      content: Text(message(context.l10n)),
      actions: [
        material.TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.commonOk),
        ),
      ],
    ),
  );
}
