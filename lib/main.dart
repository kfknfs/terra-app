import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/config/app_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  Object? startupError;

  if (AppConfig.useMock) {
    debugPrint('TERRA: mode MOCK aktif, Firebase tidak diinisialisasi.');
  } else {
    try {
      await Firebase.initializeApp();
    } catch (error, stackTrace) {
      startupError = error;
      debugPrint('TERRA: gagal menginisialisasi Firebase: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  runApp(ProviderScope(child: TerraApp(startupError: startupError)));
}
