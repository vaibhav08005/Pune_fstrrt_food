/// Street Food Vendor AI Ordering App
/// 
/// A Flutter app for ordering street food using natural language and voice.
/// Supports Marathi, Hindi, and English.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'config/app_config.dart';
import 'config/app_theme.dart';
import 'providers/menu_provider.dart';
import 'providers/order_provider.dart';
import 'providers/chat_provider.dart';
import 'providers/auth_provider.dart';
import 'screens/customer/home_screen.dart';
import 'screens/vendor/vendor_login_screen.dart';
import 'screens/vendor/dashboard_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const StreetFoodApp());
}

class StreetFoodApp extends StatelessWidget {
  const StreetFoodApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => MenuProvider()),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
      ],
      child: MaterialApp(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        
        // Theme
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system,
        
        // Localization
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('en'), // English
          Locale('hi'), // Hindi
          Locale('mr'), // Marathi
        ],
        
        // Routes
        initialRoute: '/',
        routes: {
          '/': (context) => const HomeScreen(),
          '/vendor': (context) => const _VendorAuthWrapper(),
        },
      ),
    );
  }
}

/// Wrapper that checks auth state before showing vendor screens
class _VendorAuthWrapper extends StatelessWidget {
  const _VendorAuthWrapper();

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    
    if (authProvider.isVendorLoggedIn) {
      return const VendorDashboardScreen();
    } else {
      return const VendorLoginScreen();
    }
  }
}

