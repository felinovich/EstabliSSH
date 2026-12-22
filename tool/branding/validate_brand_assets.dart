import 'dart:io';

Future<void> main() async {
  final result = await Process.run('python3', [
    'tool/branding/branding_pipeline.py',
    'validate',
  ]);
  stdout.write(result.stdout);
  stderr.write(result.stderr);
  if (result.exitCode != 0) {
    exit(result.exitCode);
  }
}
