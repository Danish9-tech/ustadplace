import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustadplace_admin/screens/admin_auth_screen.dart';
import 'package:ustadplace_admin/screens/admin_fleet_and_jobs.dart';
import 'package:ustadplace_admin/screens/admin_overview_and_controls.dart';
import 'package:ustadplace_admin/services/admin_supabase_service.dart';
import 'package:ustadplace_admin/theme/admin_theme.dart';

void main() {
  testWidgets('AdminAuthScreen renders login fields and Explore Live Admin Demo CTA', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AdminTheme.light(),
        home: AdminAuthScreen(onAuthenticated: () {}),
      ),
    );
    expect(find.text('UstadPlace Admin'), findsOneWidget);
    expect(find.text('Sign In to Admin Command'), findsOneWidget);
    expect(find.text('Explore Live Admin Demo'), findsOneWidget);
  });

  testWidgets('AdminControlsTab renders Global App Switches and Pilot Zones in demo mode', (tester) async {
    AdminSupabaseService.instance.enterDemoSandbox();
    await tester.pumpWidget(
      MaterialApp(
        theme: AdminTheme.light(),
        home: Scaffold(
          body: AdminControlsTab(onSignedOut: () {}),
        ),
      ),
    );
    expect(find.text('Global App Switches'), findsOneWidget);
    expect(find.text('10s Auto-Dispatch Ring'), findsOneWidget);
    expect(find.text('Require CNIC KYC to Bid'), findsOneWidget);
  });

  testWidgets('AdminFleetKycTab renders KYC queue in demo mode', (tester) async {
    AdminSupabaseService.instance.enterDemoSandbox();
    await tester.pumpWidget(
      MaterialApp(
        theme: AdminTheme.light(),
        home: const Scaffold(
          body: AdminFleetKycTab(initialSegment: 0),
        ),
      ),
    );
    expect(find.text('Ansar Ahmed'), findsOneWidget);
    expect(find.text('Kamran Plumber'), findsOneWidget);
  });
}
