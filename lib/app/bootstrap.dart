import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'adaptive_app.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
}

class EstabliSSHApp extends ConsumerWidget {
  const EstabliSSHApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const AdaptiveApp();
  }
}
