import 'package:flutter/material.dart';

import 'api/auth_store.dart';
import 'config.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';

final GlobalKey<NavigatorState> navKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AuthStore.load();

  // On logout (or expired token) drop any open detail screens.
  AuthStore.loggedIn.addListener(() {
    if (!AuthStore.loggedIn.value) {
      navKey.currentState?.popUntil((route) => route.isFirst);
    }
  });

  runApp(const StayApp());
}

class StayApp extends StatelessWidget {
  const StayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      navigatorKey: navKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF2E7D6B), useMaterial3: true),
      home: ValueListenableBuilder<bool>(
        valueListenable: AuthStore.loggedIn,
        builder: (context, loggedIn, _) =>
            loggedIn ? const HomeScreen() : const LoginScreen(),
      ),
    );
  }
}
