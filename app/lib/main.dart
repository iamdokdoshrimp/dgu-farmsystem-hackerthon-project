import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app_shell.dart';
import 'firebase_options.dart';
import 'splash_screen.dart';
import 'theme/stage_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const useFake = bool.fromEnvironment('USE_FAKE_FEED');

  if (!useFake) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (e, st) {
      debugPrint('Firebase initialize failed: $e');
      debugPrint('$st');
    }
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final baseTheme = ThemeData(
      useMaterial3: true,
      // 홈 밖 화면(말투·나이 선택, 상담 지원 등)의 기본색. 움이 갈색과 맞춘다.
      colorSchemeSeed: StageTheme.seed.header,
    );

    return MaterialApp(
      title: '그로미',
      debugShowCheckedModeBanner: false,
      theme: baseTheme.copyWith(
        textTheme: baseTheme.textTheme.copyWith(
          bodyLarge: baseTheme.textTheme.bodyLarge?.copyWith(fontSize: 18),
          bodyMedium: baseTheme.textTheme.bodyMedium?.copyWith(fontSize: 17),
          bodySmall: baseTheme.textTheme.bodySmall?.copyWith(fontSize: 16),
        ),
      ),
      home: const SplashGate(child: AppShell()),
    );
  }
}
