import 'package:establissh/core/localization/formatters.dart';
import 'package:cupertino_ui/cupertino_ui.dart' as cupertino;
import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as material;

import '../../platform/app_platform.dart';
import '../../theme/app_theme_mode.dart';

class AdaptiveThemeSelector extends StatelessWidget {
  const AdaptiveThemeSelector({
    super.key,
    required this.platform,
    required this.value,
    required this.onChanged,
  });

  final AppPlatform platform;
  final AppThemeMode value;
  final ValueChanged<AppThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    switch (platform) {
      case AppPlatform.windows:
        return fluent.ComboBox<AppThemeMode>(
          value: value,
          items: [
            fluent.ComboBoxItem(
              value: AppThemeMode.system,
              child: Text(context.l10n.themeSystem),
            ),
            fluent.ComboBoxItem(
              value: AppThemeMode.light,
              child: Text(context.l10n.themeLight),
            ),
            fluent.ComboBoxItem(
              value: AppThemeMode.dark,
              child: Text(context.l10n.themeDark),
            ),
          ],
          onChanged: (mode) {
            if (mode != null) onChanged(mode);
          },
        );
      case AppPlatform.macos:
      case AppPlatform.ios:
        return cupertino.CupertinoSlidingSegmentedControl<AppThemeMode>(
          groupValue: value,
          children: {
            AppThemeMode.system: Text(context.l10n.themeSystem),
            AppThemeMode.light: Text(context.l10n.themeLight),
            AppThemeMode.dark: Text(context.l10n.themeDark),
          },
          onValueChanged: (mode) {
            if (mode != null) onChanged(mode);
          },
        );
      case AppPlatform.linux:
      case AppPlatform.android:
        return material.SegmentedButton<AppThemeMode>(
          segments: [
            material.ButtonSegment(
              value: AppThemeMode.system,
              label: Text(context.l10n.themeSystem),
            ),
            material.ButtonSegment(
              value: AppThemeMode.light,
              label: Text(context.l10n.themeLight),
            ),
            material.ButtonSegment(
              value: AppThemeMode.dark,
              label: Text(context.l10n.themeDark),
            ),
          ],
          selected: {value},
          onSelectionChanged: (selection) => onChanged(selection.first),
        );
    }
  }
}
