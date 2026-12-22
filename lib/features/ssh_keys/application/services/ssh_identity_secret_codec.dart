import 'dart:convert';

class DecodedSshIdentitySecret {
  const DecodedSshIdentitySecret({
    required this.privateKeyPem,
    required this.passphrase,
    required this.isLegacyPassphraseOnly,
  });

  final String? privateKeyPem;
  final String? passphrase;
  final bool isLegacyPassphraseOnly;
}

class SshIdentitySecretCodec {
  const SshIdentitySecretCodec();

  static const _currentVersion = 1;

  String encode({required String privateKeyPem, String? passphrase}) {
    final payload = <String, Object?>{
      'version': _currentVersion,
      'privateKeyPem': privateKeyPem,
      'passphrase': passphrase,
    };
    return jsonEncode(payload);
  }

  DecodedSshIdentitySecret decode(String rawSecret) {
    final trimmed = rawSecret.trim();
    if (trimmed.isEmpty) {
      return const DecodedSshIdentitySecret(
        privateKeyPem: null,
        passphrase: null,
        isLegacyPassphraseOnly: false,
      );
    }

    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map<String, dynamic>) {
        return DecodedSshIdentitySecret(
          privateKeyPem: decoded['privateKeyPem'] as String?,
          passphrase: decoded['passphrase'] as String?,
          isLegacyPassphraseOnly: false,
        );
      }
    } catch (_) {
      // Formato heredado: contenido directo de frase de contraseña.
    }

    return DecodedSshIdentitySecret(
      privateKeyPem: null,
      passphrase: trimmed,
      isLegacyPassphraseOnly: true,
    );
  }
}
