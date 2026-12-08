import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/pro_dashboard_screen.dart';
import 'services/background_gps_service.dart';
import 'services/pro_push_dispatch_service.dart';
import 'services/pro_supabase_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ProSupabaseService.instance.initialize();
  await BackgroundGpsController.instance.configure();
  await ProPushDispatchService.instance.initialize();
  runApp(const UstadPlaceProApp());
}

class UstadPlaceProApp extends StatelessWidget {
  const UstadPlaceProApp({super.key});

  @override
  Widget build(BuildContext context) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF10B981),
        primary: const Color(0xFF09090B),
        secondary: const Color(0xFF059669),
      ),
    );
    return MaterialApp(
      title: 'UstadPlace Pro',
      debugShowCheckedModeBanner: false,
      theme: base.copyWith(
        textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme),
      ),
      home: const ProDashboardScreen(),
    );
  }
}
