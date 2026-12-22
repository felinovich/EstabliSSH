import 'package:flutter/widgets.dart';

abstract final class ProductIdentity {
  static const name = 'EstabliSSH';
  static const sponsor = 'Felmabit';
  static const _defaultSite = 'https://establissh.felmabit.com/';
  static String get website {
    final url = Uri.tryParse(
      const String.fromEnvironment(
        'ESTABLISSH_SITE',
        defaultValue: _defaultSite,
      ),
    );
    return url != null &&
            url.scheme == 'https' &&
            url.host.isNotEmpty &&
            url.userInfo.isEmpty &&
            !url.hasQuery &&
            !url.hasFragment
        ? url.toString()
        : _defaultSite;
  }
}

enum EstabliSSHBrandVariant { light, dark, monochromeWhite, monochromeDark }

class EstabliSSHLogo extends StatelessWidget {
  const EstabliSSHLogo({super.key, required this.variant, this.height = 64});

  final EstabliSSHBrandVariant variant;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      _assetForVariant(variant),
      height: height,
      fit: BoxFit.contain,
      semanticLabel: ProductIdentity.name,
    );
  }
}

class EstabliSSHSymbol extends StatelessWidget {
  const EstabliSSHSymbol({super.key, this.size = 64});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/branding/symbols/establissh-symbol-terminal.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      semanticLabel: ProductIdentity.name,
    );
  }
}

class EstabliSSHAppIcon extends StatelessWidget {
  const EstabliSSHAppIcon({super.key, this.size = 64});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/branding/icons/app-icon-master-1024.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      semanticLabel: 'EstabliSSH app icon',
    );
  }
}

String _assetForVariant(EstabliSSHBrandVariant variant) {
  switch (variant) {
    case EstabliSSHBrandVariant.light:
      return 'assets/branding/logos/light/establissh-logo-light.png';
    case EstabliSSHBrandVariant.dark:
      return 'assets/branding/logos/dark/establissh-logo-dark.png';
    case EstabliSSHBrandVariant.monochromeWhite:
      return 'assets/branding/logos/monochrome/establissh-logo-white.png';
    case EstabliSSHBrandVariant.monochromeDark:
      return 'assets/branding/logos/monochrome/establissh-logo-black.png';
  }
}
