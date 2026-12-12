import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'config/app_config.dart';
import 'firebase_options.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (AppConfig.useFirebase) {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  }
  AuthService.instance.init();
  runApp(const OutlierApp());
}

class OutlierApp extends StatelessWidget {
  const OutlierApp({super.key});

  ThemeData _theme(Brightness b) => ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF4F46E5),
        brightness: b,
        appBarTheme: const AppBarTheme(centerTitle: false, scrolledUnderElevation: 0),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: AppState.instance,
        builder: (_, __) => MaterialApp(
          title: 'Outlier',
          debugShowCheckedModeBanner: false,
          theme: _theme(Brightness.light),
          darkTheme: _theme(Brightness.dark),
          themeMode: AppState.instance.themeMode,
          home: ValueListenableBuilder<bool>(
            valueListenable: AuthService.instance.signedIn,
            builder: (_, ok, __) => ok ? const HomeShell() : const LoginScreen(),
          ),
        ),
      );
}
