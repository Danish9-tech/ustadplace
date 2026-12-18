import 'package:flutter/material.dart';
import 'screens/admin_auth_screen.dart';
import 'screens/admin_shell_screen.dart';
import 'services/admin_supabase_service.dart';
import 'theme/admin_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AdminSupabaseService.instance.initialize();
  runApp(const UstadPlaceAdminApp());
}

class UstadPlaceAdminApp extends StatefulWidget {
  const UstadPlaceAdminApp({super.key});

  @override
  State<UstadPlaceAdminApp> createState() => _UstadPlaceAdminAppState();
}

class _UstadPlaceAdminAppState extends State<UstadPlaceAdminApp> {
  @override
  Widget build(BuildContext context) {
    final authenticated = AdminSupabaseService.instance.hasAdminSession;

    return AnimatedBuilder(
      animation: AdminThemeController.instance,
      builder: (context, _) => MaterialApp(
        title: 'UstadPlace Admin',
        debugShowCheckedModeBanner: false,
        theme: AdminTheme.current,
        home: authenticated
            ? AdminShellScreen(onSignedOut: () => setState(() {}))
            : AdminAuthScreen(onAuthenticated: () => setState(() {})),
      ),
    );
  }
}
