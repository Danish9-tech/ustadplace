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
  bool _isDark = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UstadPlace Pro',
      debugShowCheckedModeBanner: false,
      theme: ProTheme.light(),
      darkTheme: ProTheme.dark(),
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      home: AnnotatedRegion<SystemUiOverlayStyle>(
        value: _isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: Directionality(
          textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: ProEntryGate(
            authenticatedBuilder: (onSignedOut) => ProShellScreen(
              isUrdu: _isUrdu,
              isDark: _isDark,
              onToggleLanguage: () => setState(() => _isUrdu = !_isUrdu),
              onToggleDark: () => setState(() => _isDark = !_isDark),
              onSignedOut: onSignedOut,
            ),
          ),
        ),
      ),
    );
  }
}
