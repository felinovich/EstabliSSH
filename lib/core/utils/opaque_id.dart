import 'dart:math';

String newOpaqueId(String prefix) {
  final random = Random.secure();
  final timestamp = DateTime.now().toUtc().millisecondsSinceEpoch;
  final entropy = List<int>.generate(
    10,
    (_) => random.nextInt(256),
  ).map((value) => value.toRadixString(16).padLeft(2, '0')).join();
  return '${prefix}_${timestamp}_$entropy';
}
