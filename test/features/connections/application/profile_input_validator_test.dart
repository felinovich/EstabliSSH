import 'package:flutter_test/flutter_test.dart';
import 'package:establissh/features/connections/application/validation/profile_input_validator.dart';
import 'package:establissh/features/connections/domain/entities/connection_profile.dart';

void main() {
  const validator = ProfileInputValidator();

  test('valida hosts IPv4, IPv6 y dominio', () {
    expect(validator.validateHost('192.168.10.1'), isNull);
    expect(validator.validateHost('2001:db8::8a2e:370:7334'), isNull);
    expect(validator.validateHost('establissh.local'), isNull);
  });

  test('rechaza hosts inválidos', () {
    expect(validator.validateHost(''), isNotNull);
    expect(validator.validateHost('bad host'), isNotNull);
    expect(validator.validateHost('300.1.1.1'), isNotNull);
  });

  test('valida puertos de rango', () {
    expect(validator.validatePort('1'), isNull);
    expect(validator.validatePort('22'), isNull);
    expect(validator.validatePort('65535'), isNull);
    expect(validator.validatePort('0'), isNotNull);
    expect(validator.validatePort('65536'), isNotNull);
  });

  test('valida consistencia de autenticación', () {
    expect(
      validator.validateAuthenticationConsistency(
        authKind: AuthenticationKind.key,
        identityId: null,
        wantsStoredPassword: false,
      ),
      isNotNull,
    );
    expect(
      validator.validateAuthenticationConsistency(
        authKind: AuthenticationKind.password,
        identityId: null,
        wantsStoredPassword: true,
      ),
      isNull,
    );
    expect(
      validator.validateAuthenticationConsistency(
        authKind: AuthenticationKind.interactive,
        identityId: null,
        wantsStoredPassword: true,
      ),
      isNotNull,
    );
  });
}
