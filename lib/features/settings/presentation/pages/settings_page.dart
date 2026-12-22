import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' as material;

import '../../../../app/providers.dart';
import '../../../../core/localization/formatters.dart';
import '../../../../core/platform/app_platform.dart';
import '../../../../core/security/credential_store.dart';
import '../../../../core/ui/adaptive/adaptive_scaffold.dart';
import '../../../../core/ui/adaptive/adaptive_theme_selector.dart';
import '../../../../core/ui/adaptive/language_selector.dart';
import '../../../../core/ui/branding/establissh_branding.dart';
import '../../domain/entities/app_preferences.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final platform = ref.watch(appPlatformProvider);
    final preferences = ref.watch(appPreferencesProvider);
    final secureStoreStatus = ref.watch(credentialStoreAvailabilityProvider);
    final appMetadata = ref.watch(appMetadataProvider);

    return AdaptiveScaffold(
      platform: platform,
      title: context.l10n.navSettings,
      child: material.Material(
        color: material.Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: preferences.when(
            data: (data) => _SettingsView(
              platform: platform,
              preferences: data,
              secureStatus: secureStoreStatus.asData?.value,
              appMetadata: appMetadata,
              onChanged: (updated) async {
                await ref.read(preferencesRepositoryProvider).save(updated);
              },
            ),
            error: (error, stackTrace) => Text(context.l10n.errorLoad),
            loading: () =>
                const Center(child: material.CircularProgressIndicator()),
          ),
        ),
      ),
    );
  }
}

class _SettingsView extends StatefulWidget {
  const _SettingsView({
    required this.platform,
    required this.preferences,
    required this.onChanged,
    required this.appMetadata,
    this.secureStatus,
  });

  final AppPlatform platform;
  final AppPreferences preferences;
  final CredentialStoreAvailability? secureStatus;
  final AppMetadata appMetadata;
  final Future<void> Function(AppPreferences updated) onChanged;

  @override
  State<_SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<_SettingsView> {
  late AppPreferences _current;
  bool _isSaving = false;
  bool _saveFailed = false;

  @override
  void initState() {
    super.initState();
    _current = widget.preferences;
  }

  @override
  void didUpdateWidget(covariant _SettingsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.preferences != widget.preferences) {
      _current = widget.preferences;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, box) {
                  final dual =
                      box.maxWidth >= 740 &&
                      MediaQuery.textScalerOf(context).scale(14) <= 17;
                  return Wrap(
                    spacing: 24,
                    runSpacing: 20,
                    children: [
                      for (final section in [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.l10n.settingsAppearance,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 12),
                            AdaptiveThemeSelector(
                              platform: widget.platform,
                              value: _current.themeMode,
                              onChanged: (mode) =>
                                  _save(_current.copyWith(themeMode: mode)),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.l10n.settingsLanguage,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 12),
                            LanguageSelector(
                              platform: widget.platform,
                              value: _current.localeCode,
                              onChanged: _isSaving
                                  ? null
                                  : (code) => _save(
                                      _current.copyWith(localeCode: code),
                                    ),
                            ),
                          ],
                        ),
                      ])
                        SizedBox(
                          width: dual ? (box.maxWidth - 24) / 2 : box.maxWidth,
                          child: section,
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),
              Text(
                context.l10n.settingsTransferSettings,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              Column(
                children: [
                  material.TextFormField(
                    initialValue: _current.perServerConcurrency.toString(),
                    decoration: material.InputDecoration(
                      labelText: context.l10n.settingsConcurrencyPerServer,
                    ),
                    keyboardType: TextInputType.number,
                    onFieldSubmitted: (value) {
                      final parsed = int.tryParse(value);
                      if (parsed != null && parsed > 0) {
                        _save(_current.copyWith(perServerConcurrency: parsed));
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  material.TextFormField(
                    initialValue: _current.globalConcurrency.toString(),
                    decoration: material.InputDecoration(
                      labelText: context.l10n.settingsGlobalConcurrency,
                    ),
                    keyboardType: TextInputType.number,
                    onFieldSubmitted: (value) {
                      final parsed = int.tryParse(value);
                      if (parsed != null && parsed > 0) {
                        _save(_current.copyWith(globalConcurrency: parsed));
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Icon(
                    widget.secureStatus == CredentialStoreAvailability.available
                        ? material.Icons.lock_outline
                        : material.Icons.info_outline,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _secureStoreMessage(widget.secureStatus),
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              _buildAboutSection(context),
              if (_isSaving) ...[
                const SizedBox(height: 12),
                const material.LinearProgressIndicator(),
              ],
              if (_saveFailed) ...[
                const SizedBox(height: 12),
                Text(
                  context.l10n.errorSave,
                  style: const TextStyle(color: material.Colors.red),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save(AppPreferences updated) async {
    if (_isSaving) return;
    setState(() {
      _isSaving = true;
      _saveFailed = false;
      _current = updated;
    });
    try {
      await widget.onChanged(updated);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saveFailed = true;
          _current = widget.preferences;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Widget _buildAboutSection(BuildContext context) {
    final metadata = widget.appMetadata;
    final version = metadata.version;
    final buildNumber = metadata.buildNumber;
    final brightness = material.Theme.of(context).brightness;
    final logoVariant = brightness == material.Brightness.dark
        ? EstabliSSHBrandVariant.dark
        : EstabliSSHBrandVariant.light;

    return material.Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const EstabliSSHAppIcon(size: 48),
                const SizedBox(width: 12),
                Expanded(
                  child: EstabliSSHLogo(variant: logoVariant, height: 42),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              context.l10n.settingsAboutTitle,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(context.l10n.aboutProductDescription),
            const SizedBox(height: 12),
            Text('${context.l10n.aboutAppNameLabel}: ${ProductIdentity.name}'),
            Text('${context.l10n.aboutVersionLabel}: $version'),
            Text('${context.l10n.aboutBuildLabel}: $buildNumber'),
            Text(
              '${context.l10n.aboutBackedByLabel}: ${ProductIdentity.sponsor}',
            ),
            Text(context.l10n.aboutOpenSourceValue),
            Text(context.l10n.aboutLicenseFamilyValue),
            Text(
              '${context.l10n.aboutWebsiteLabel}: ${ProductIdentity.website}',
            ),
            const SizedBox(height: 8),
            material.TextButton(
              onPressed: () {
                material.showLicensePage(
                  context: context,
                  applicationName: ProductIdentity.name,
                  applicationVersion: metadata.fullVersion,
                );
              },
              child: Text(context.l10n.aboutThirdPartyLicenses),
            ),
          ],
        ),
      ),
    );
  }

  String _secureStoreMessage(CredentialStoreAvailability? status) {
    switch (status) {
      case CredentialStoreAvailability.available:
        return context.l10n.settingsSecureStorageAvailable;
      case CredentialStoreAvailability.locked:
        return context.l10n.settingsStoreLocked;
      case CredentialStoreAvailability.unavailable:
        return context.l10n.settingsStoreUnavailable;
      case null:
        return context.l10n.settingsCheckingStore;
    }
  }
}
