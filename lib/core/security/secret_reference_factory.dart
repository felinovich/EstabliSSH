import 'dart:math';

class SecretReferenceFactory {
  const SecretReferenceFactory();

  String next() {
    final random = Random.secure();
    final now = DateTime.now().toUtc().microsecondsSinceEpoch;
    final entropy = List<int>.generate(8, (_) => random.nextInt(256));
    final encoded = entropy
        .map((value) => value.toRadixString(16).padLeft(2, '0'))
        .join();
    return 'secret_${now}_$encoded';
  }
}
