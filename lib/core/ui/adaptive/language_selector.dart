import 'package:cupertino_ui/cupertino_ui.dart' as cupertino;
import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as material;

import '../../localization/formatters.dart';
import '../../localization/languages.dart';
import '../../platform/app_platform.dart';

class LanguageSelector extends StatefulWidget {
  const LanguageSelector({
    super.key,
    required this.platform,
    required this.value,
    required this.onChanged,
  });
  final AppPlatform platform;
  final String value;
  final ValueChanged<String>? onChanged;

  @override
  State<LanguageSelector> createState() => _LanguageSelectorState();
}

class _LanguageSelectorState extends State<LanguageSelector> {
  bool expanded = false;
  String query = '';

  Widget button(Widget child, VoidCallback? action) =>
      switch (widget.platform) {
        AppPlatform.windows => fluent.Button(onPressed: action, child: child),
        AppPlatform.macos || AppPlatform.ios => cupertino.CupertinoButton(
          onPressed: action,
          child: child,
        ),
        _ => material.OutlinedButton(onPressed: action, child: child),
      };

  @override
  Widget build(BuildContext context) {
    final choices = {
      'system': context.l10n.settingsSystemLanguage,
      ...languageNames,
    };
    final hint = context.l10n.settingsSearchLanguages;
    void search(String value) =>
        setState(() => query = value.trim().toLowerCase());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: expanded,
          label: context.l10n.settingsLanguage,
          child: button(
            Text(choices[widget.value]!),
            widget.onChanged == null
                ? null
                : () => setState(() {
                    expanded = !expanded;
                    query = '';
                  }),
          ),
        ),
        if (expanded) ...[
          const SizedBox(height: 8),
          switch (widget.platform) {
            AppPlatform.windows => fluent.TextBox(
              placeholder: hint,
              onChanged: search,
            ),
            AppPlatform.ios ||
            AppPlatform.macos => cupertino.CupertinoSearchTextField(
              placeholder: hint,
              onChanged: search,
            ),
            _ => material.TextField(
              decoration: material.InputDecoration(labelText: hint),
              onChanged: search,
            ),
          },
          for (final entry in choices.entries)
            if (entry.value.toLowerCase().contains(query) ||
                entry.key.startsWith(query))
              Semantics(
                selected: widget.value == entry.key,
                child: button(
                  Text(
                    '${entry.key == widget.value ? "✓ " : ""}${entry.value}',
                  ),
                  widget.onChanged == null
                      ? null
                      : () {
                          setState(() => expanded = false);
                          widget.onChanged!(entry.key);
                        },
                ),
              ),
        ],
      ],
    );
  }
}
