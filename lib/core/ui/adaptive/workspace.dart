import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

class WorkspaceColors {
  const WorkspaceColors(this.dark);
  final bool dark;
  static const rail = Color(0xff101c2b);
  static const mint = Color(0xff72efda);
  Color get base => dark ? const Color(0xff101a26) : const Color(0xfff3f6f8);
  Color get panel => dark ? const Color(0xff142331) : const Color(0xffffffff);
  Color get inset => dark ? const Color(0xff1c2f40) : base;
  Color get ink => dark ? const Color(0xffe8f1f5) : const Color(0xff182938);
  Color get muted => dark ? const Color(0xffaec2d0) : const Color(0xff4f6576);
  Color get border => dark ? const Color(0xff2a4052) : const Color(0xffd7e2e9);
  Color get accent => dark ? const Color(0xff79eed8) : const Color(0xff0b6458);
  Color get selection =>
      dark ? const Color(0xff20453f) : const Color(0xffd9f6ed);
  static WorkspaceColors of(BuildContext context) =>
      WorkspaceColors(m.Theme.of(context).brightness == Brightness.dark);
}

m.ThemeData workspaceTheme(m.ThemeData theme) {
  final p = WorkspaceColors(theme.brightness == Brightness.dark);
  final shape = m.RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
    side: BorderSide(color: p.border),
  );
  final field = m.OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: BorderSide(color: p.border),
  );
  return theme.copyWith(
    colorScheme: theme.colorScheme.copyWith(
      primary: p.accent,
      onPrimary: p.panel,
      surface: p.panel,
      onSurface: p.ink,
      onSurfaceVariant: p.muted,
      surfaceContainerHighest: p.inset,
      outlineVariant: p.border,
      secondaryContainer: p.selection,
    ),
    scaffoldBackgroundColor: p.base,
    textTheme: theme.textTheme.apply(bodyColor: p.ink, displayColor: p.ink),
    cardTheme: m.CardThemeData(
      color: p.panel,
      elevation: 0,
      shape: shape,
      margin: EdgeInsets.zero,
    ),
    dividerTheme: m.DividerThemeData(color: p.border, space: 1, thickness: 1),
    dialogTheme: m.DialogThemeData(
      backgroundColor: p.panel,
      shape: shape,
      titleTextStyle: theme.textTheme.titleLarge!.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: p.ink,
      ),
    ),
    inputDecorationTheme: m.InputDecorationThemeData(
      isDense: true,
      filled: true,
      fillColor: p.panel,
      border: field,
      enabledBorder: field,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    ),
    filledButtonTheme: m.FilledButtonThemeData(
      style: m.FilledButton.styleFrom(
        backgroundColor: p.accent,
        foregroundColor: p.panel,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
    listTileTheme: m.ListTileThemeData(
      textColor: p.ink,
      iconColor: p.accent,
      selectedTileColor: p.selection,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    ),
  );
}

class WorkspacePanel extends StatelessWidget {
  const WorkspacePanel({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) =>
      m.Card(clipBehavior: Clip.antiAlias, child: child);
}

class WorkspaceToolbar extends StatelessWidget {
  const WorkspaceToolbar({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight:
          (MediaQuery.sizeOf(context).height -
              MediaQuery.viewInsetsOf(context).bottom) *
          .36,
    ),
    child: SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: child,
      ),
    ),
  );
}

class WorkspaceRow extends StatelessWidget {
  const WorkspaceRow({
    super.key,
    required this.title,
    required this.subtitle,
    this.trailing,
    required this.icon,
  });
  final Widget title, subtitle;
  final Widget? trailing;
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    final p = WorkspaceColors.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final compact =
            box.maxWidth <
            640 * MediaQuery.textScalerOf(context).scale(14) / 14;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (box.maxWidth > 300) ...[
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: p.selection,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: p.accent, size: 18),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DefaultTextStyle.merge(
                      style: TextStyle(
                        color: p.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                      child: title,
                    ),
                    const SizedBox(height: 4),
                    DefaultTextStyle.merge(
                      style: TextStyle(
                        color: p.muted,
                        fontSize: 13,
                        height: 1.45,
                        fontFamily: 'monospace',
                      ),
                      child: subtitle,
                    ),
                    if (compact && trailing != null) trailing!,
                  ],
                ),
              ),
              if (!compact && trailing != null)
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: box.maxWidth * .46),
                  child: trailing!,
                ),
            ],
          ),
        );
      },
    );
  }
}

class WorkspaceEmpty extends StatelessWidget {
  const WorkspaceEmpty(this.icon, this.message, {super.key});
  final IconData icon;
  final String message;
  @override
  Widget build(BuildContext context) {
    final p = WorkspaceColors.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.selection,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: p.accent, size: 26),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: p.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
