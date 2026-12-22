class HostVerificationPrompt {
  const HostVerificationPrompt({
    required this.host,
    required this.port,
    required this.algorithm,
    required this.fingerprint,
    required this.reason,
    this.previousFingerprint,
  });

  final String host;
  final int port;
  final String algorithm;
  final String fingerprint;
  final HostVerificationReason reason;
  final String? previousFingerprint;
}

enum HostVerificationReason { unknown, keyChanged, revoked }

enum HostVerificationAction { reject, trust, replaceTrust }

class KeyboardInteractivePrompt {
  const KeyboardInteractivePrompt({
    required this.title,
    required this.instruction,
    required this.prompts,
  });

  final String title;
  final String instruction;
  final List<KeyboardInteractiveQuestion> prompts;
}

class KeyboardInteractiveQuestion {
  const KeyboardInteractiveQuestion({required this.text, required this.echo});

  final String text;
  final bool echo;
}
