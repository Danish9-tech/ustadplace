import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/pro_shell_screen.dart';
import 'screens/pro_splash_and_auth.dart';
import 'services/background_gps_service.dart';
import 'services/pro_push_dispatch_service.dart';
import 'services/pro_supabase_service.dart';
import 'theme/pro_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ProSupabaseService.instance.initialize();
  await BackgroundGpsController.instance.configure();
  await ProPushDispatchService.instance.initialize();
  runApp(const UstadPlaceProApp());
}

class UstadPlaceProApp extends StatefulWidget {
  const UstadPlaceProApp({super.key});

  @override
  State<UstadPlaceProApp> createState() => _UstadPlaceProAppState();
}

class _UstadPlaceProAppState extends State<UstadPlaceProApp> {
  bool _isUrdu = false;
  ThemeMode? _themeOverride;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UstadPlace Pro',
      debugShowCheckedModeBanner: false,
      theme: ProTheme.light(),
      darkTheme: ProTheme.dark(),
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
              child: ProEntryGate(
                authenticatedBuilder: (onSignedOut) => ProShellScreen(
                  isUrdu: _isUrdu,
                  isDark: isDark,
                  onToggleLanguage: () => setState(() => _isUrdu = !_isUrdu),
                  onToggleDark: () => setState(() => _themeOverride =
                      isDark ? ThemeMode.light : ThemeMode.dark),
                  onSignedOut: onSignedOut,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
