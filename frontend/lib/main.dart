import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'providers/auth_provider.dart';
import 'providers/config_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/monitor/monitor_home.dart';
import 'screens/controller/dashboard.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  runApp(const BabyInspectApp());
}

class BabyInspectApp extends StatelessWidget {
  const BabyInspectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProxyProvider<AuthProvider, ConfigProvider>(
          create: (_) => ConfigProvider(),
          update: (_, auth, config) => config!..updateAuth(auth),
        ),
      ],
      child: Consumer<AuthProvider>(
        builder: (context, auth, child) {
          return MaterialApp(
            title: '婴儿监护',
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(
                seedColor: Colors.blue,
                primary: Colors.blue,
                secondary: Colors.cyan,
              ),
              useMaterial3: true,
            ),
            home: auth.isAuthenticated
                ? auth.isController
                    ? const ControllerDashboard()
                    : const MonitorHomeScreen()
                : const LoginScreen(),
            routes: {
              '/login': (_) => const LoginScreen(),
              '/controller': (_) => const ControllerDashboard(),
              '/monitor': (_) => const MonitorHomeScreen(),
            },
          );
        },
      ),
    );
  }
}