import 'dart:io';

import 'package:establissh/features/sessions/domain/entities/session_prompts.dart';

String readSshEnv(String key) =>
    Platform.environment['ESTABLISSH_TEST_SSH_$key'] ??
    Platform.environment['NEXO_TEST_SSH_$key'] ??
    '';

final expectedFingerprint = readSshEnv('FINGERPRINT');
final _portValue = readSshEnv('PORT');
final testPort = int.tryParse(_portValue.isEmpty ? '22' : _portValue) ?? 0;
bool get isolatedHostReady =>
    RegExp(r'^SHA256:[A-Za-z0-9+/]{43}$').hasMatch(expectedFingerprint) &&
    testPort > 0 &&
    testPort <= 65535;

Future<HostVerificationAction> verifyTestHost(
  HostVerificationPrompt prompt,
) async =>
    prompt.reason == HostVerificationReason.unknown &&
        prompt.fingerprint == expectedFingerprint
    ? HostVerificationAction.trust
    : HostVerificationAction.reject;
