import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'config/app_config.dart';
import 'firebase_options.dart';
import 'screens/dashboard_screen.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';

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
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Outlier',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: const Color(0xFF3F51B5), useMaterial3: true),
        home: ValueListenableBuilder<bool>(
          valueListenable: AuthService.instance.signedIn,
          builder: (_, ok, __) => ok ? const DashboardScreen() : const LoginScreen(),
        ),
      );
}
