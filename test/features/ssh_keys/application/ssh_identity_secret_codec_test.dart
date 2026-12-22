import 'package:flutter_test/flutter_test.dart';
import 'package:establissh/features/ssh_keys/application/services/ssh_identity_secret_codec.dart';

void main() {
  const codec = SshIdentitySecretCodec();

  test('codifica y decodifica clave privada con passphrase opcional', () {
    final raw = codec.encode(
      privateKeyPem: '-----BEGIN OPENSSH PRIVATE KEY-----',
      passphrase: 'secret',
    );
    final decoded = codec.decode(raw);

    expect(decoded.privateKeyPem, contains('BEGIN OPENSSH PRIVATE KEY'));
    expect(decoded.passphrase, equals('secret'));
    expect(decoded.isLegacyPassphraseOnly, isFalse);
  });

  test('interpreta formato heredado como passphrase sin clave', () {
    final decoded = codec.decode('legacy-passphrase');
    expect(decoded.privateKeyPem, isNull);
    expect(decoded.passphrase, equals('legacy-passphrase'));
    expect(decoded.isLegacyPassphraseOnly, isTrue);
  });
}
