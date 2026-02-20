import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/ctf_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/user_provider.dart';
import 'providers/premium_provider.dart';
import 'screens/splash_screen.dart';
import 'screens/main_screen.dart';
import 'theme/app_theme.dart';
import 'utils/screen_capture_provider.dart';
import 'services/connectivity_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize theme provider early
  final themeProvider = ThemeProvider();
  await themeProvider.initialize();

  // Initialize connectivity service
  final connectivityService = ConnectivityService();
  await connectivityService.initialize();

  // Core app initializations are handled in the splash screen
  // CTF data initialization is handled in the home screen
  runApp(MyApp(themeProvider: themeProvider));
}

class MyApp extends StatelessWidget {
  final ThemeProvider themeProvider;

  const MyApp({super.key, required this.themeProvider});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: themeProvider),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => CTFProvider()),
        ChangeNotifierProvider(create: (_) => PremiumProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return ScreenCaptureProvider(
            child: MaterialApp(
              title: 'CTF Events',
              theme: AppTheme.lightTheme(),
              darkTheme: AppTheme.darkTheme(),
              themeMode: themeProvider.themeMode,
              home: SplashScreen(
                nextScreen: const MainScreen(),
                minimumDuration: const Duration(seconds: 0),
              ),
              debugShowCheckedModeBanner: false,
              // Remove the builder - we'll handle overlay directly in AnimatedThemeSwitch
            ),
          );
        },
      ),
    );
  }
}
