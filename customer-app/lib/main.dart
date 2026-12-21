import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/customer_auth_screen.dart';
import 'screens/radar_home_screen.dart';
import 'services/push_service.dart';
import 'services/supabase_service.dart';
import 'theme/ustad_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await CustomerSupabaseService.instance.initialize();
  await CustomerPushService.instance.initializeAndRegister();
  runApp(const UstadPlaceCustomerApp());
}

class UstadPlaceCustomerApp extends StatefulWidget {
  const UstadPlaceCustomerApp({super.key});

  @override
  State<UstadPlaceCustomerApp> createState() => _UstadPlaceCustomerAppState();
}

class _UstadPlaceCustomerAppState extends State<UstadPlaceCustomerApp> {
  bool _isUrdu = false;
  ThemeMode? _themeOverride;

  @override
  Widget build(BuildContext context) {
    final svc = CustomerSupabaseService.instance;
    return MaterialApp(
      title: 'UstadPlace',
      debugShowCheckedModeBanner: false,
      theme: UstadTheme.daylight(),
      darkTheme: UstadTheme.darkObsidian(),
      themeMode: _themeOverride ?? ThemeMode.system,
      home: Builder(
        builder: (ctx) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: isDark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark,
            child: Directionality(
              textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
              child: CustomerYangoIntroGate(
                child: svc.hasActiveSession
                    ? RadarHomeScreen(
                        isUrdu: _isUrdu,
                        isDark: isDark,
                        onToggleLanguage: () =>
                            setState(() => _isUrdu = !_isUrdu),
                        onToggleTheme: () => setState(() => _themeOverride =
                            isDark ? ThemeMode.light : ThemeMode.dark),
                        onSignedOut: () => setState(() {}),
                      )
                    : CustomerAuthScreen(
                        onAuthenticated: () async {
                          await CustomerPushService.instance
                              .initializeAndRegister();
                          if (mounted) setState(() {});
                        },
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}
