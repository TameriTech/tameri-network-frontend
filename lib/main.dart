import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/screens/splash_screen.dart';
import 'core/storage/secure_storage.dart';
import 'features/auth/presentation/screens/signin_screen.dart';
import 'features/home/presentation/screens/home_screen.dart';
import 'core/services/websocket_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  WebSocketService().init(); // reconnect the realtime socket when the app resumes
  runApp(const TameriApp());
}

class TameriApp extends StatelessWidget {
  const TameriApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tameri Network',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const AppStartupRouter(),
    );
  }
}

class AppStartupRouter extends StatefulWidget {
  const AppStartupRouter({super.key});

  @override
  State<AppStartupRouter> createState() => _AppStartupRouterState();
}

class _AppStartupRouterState extends State<AppStartupRouter> {
  bool _isLoading = true;
  Widget _initialScreen = const SplashScreen();

  @override
  void initState() {
    super.initState();
    _determineStartupRoute();
  }

  Future<void> _determineStartupRoute() async {
    final hasOpenedApp = await SecureStorage.getHasOpenedApp();
    
    if (!hasOpenedApp) {
      await SecureStorage.setHasOpenedApp(true);
      setState(() {
        _initialScreen = const SplashScreen();
        _isLoading = false;
      });
      return;
    }

    final rememberMe = await SecureStorage.getRememberMe();
    final token = await SecureStorage.getToken();

    if (!rememberMe) {
      await SecureStorage.clearAll();
      setState(() {
        _initialScreen = const SignInScreen();
        _isLoading = false;
      });
      return;
    }

    if (token != null) {
      WebSocketService().connect();
      setState(() {
        _initialScreen = const HomeScreen();
        _isLoading = false;
      });
    } else {
      setState(() {
        _initialScreen = const SignInScreen();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return _initialScreen;
  }
}
