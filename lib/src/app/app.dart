import 'package:flutter/material.dart';

import '../features/signals/signal_home_page.dart';

class SignalSyncCommuteApp extends StatelessWidget {
  const SignalSyncCommuteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Signal Sync Commute',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0E5A8A),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF4F1EA),
        useMaterial3: true,
      ),
      home: const SignalHomePage(),
    );
  }
}
