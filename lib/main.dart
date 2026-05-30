import 'dart:async';

import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'src/app/app.dart';
import 'src/bootstrap.dart';

Future<void> main() async {
  await bootstrap(() => const SignalSyncCommuteApp());
  unawaited(_initializeFirebase());
}

Future<void> _initializeFirebase() async {
  try {
    await Firebase.initializeApp(
            options: DefaultFirebaseOptions.currentPlatform)
        .timeout(const Duration(seconds: 5));
  } on UnsupportedError {
    // Linux is not configured in Firebase yet. Allow local-only execution.
  } on TimeoutException {
    // Keep the app usable when Firebase is slow or blocked.
  } catch (_) {
    // Firebase sync is optional for the local-first MVP.
  }
}
